use std::collections::HashMap;

use base64::{Engine, prelude::BASE64_STANDARD};
use minisign_verify::{PublicKey, Signature};
use serde::{Deserialize, Serialize};

pub const BUILD_INFO: &str = "/build.json";

/// What `vite.config.ts` writes about each build.
#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize)]
#[cfg_attr(test, derive(Serialize))]
#[serde(rename_all = "camelCase")]
pub struct BuildInfo {
    /// When its commit was made, in seconds since 1970.
    pub built_at: u64,
    /// When something in `src-tauri` last changed, on the same clock.
    pub native_changed_at: u64,
    pub native_level: u32,
    /// The number of the pull request it shows, or nothing for a release.
    pub preview: Option<u32>,
}

#[derive(Debug)]
pub struct Bundle {
    pub info: BuildInfo,
    files: HashMap<String, Vec<u8>>,
}

impl Bundle {
    pub fn file(&self, path: &str) -> Option<&[u8]> {
        self.files.get(path).map(Vec::as_slice)
    }
}

#[derive(Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub enum Rejected {
    BadSignature,
    Unreadable,
    NeedsNewApp,
    WrongKind,
    NotNewer,
    NotConfirmed,
    NoStorage,
}

#[derive(Deserialize)]
#[cfg_attr(test, derive(Serialize))]
struct Signed {
    /// The JSON of a `Payload`, as text: the signature is for these exact bytes.
    payload: String,
    signature: String,
}

#[derive(Deserialize)]
#[cfg_attr(test, derive(Serialize))]
struct Payload {
    files: HashMap<String, String>,
}

pub struct Verifier {
    pub native_level: u32,
    key: Option<PublicKey>,
}

impl Verifier {
    /// Without a key in `builds.pub`, every downloaded build is refused.
    pub fn of_this_apk() -> Self {
        Self {
            native_level: include_str!("../../native-level.txt")
                .trim()
                .parse()
                .expect("native-level.txt holds a whole number"),
            key: decode_text(include_str!("../../builds.pub"))
                .and_then(|key| PublicKey::decode(&key).ok()),
        }
    }

    pub fn open(&self, signed: &str) -> Result<Bundle, Rejected> {
        let signed: Signed = serde_json::from_str(signed).map_err(|_| Rejected::Unreadable)?;
        self.check_signature(&signed)
            .ok_or(Rejected::BadSignature)?;

        let payload: Payload =
            serde_json::from_str(&signed.payload).map_err(|_| Rejected::Unreadable)?;
        let files = payload
            .files
            .into_iter()
            .map(|(path, content)| Ok((path, BASE64_STANDARD.decode(content)?)))
            .collect::<Result<HashMap<_, _>, base64::DecodeError>>()
            .map_err(|_| Rejected::Unreadable)?;
        if !files.contains_key("/index.html") {
            return Err(Rejected::Unreadable);
        }
        let info: BuildInfo = files
            .get(BUILD_INFO)
            .and_then(|json| serde_json::from_slice(json).ok())
            .ok_or(Rejected::Unreadable)?;
        if info.native_level > self.native_level {
            return Err(Rejected::NeedsNewApp);
        }
        Ok(Bundle { info, files })
    }

    fn check_signature(&self, signed: &Signed) -> Option<()> {
        let signature = Signature::decode(&decode_text(&signed.signature)?).ok()?;
        self.key
            .as_ref()?
            .verify(signed.payload.as_bytes(), &signature, false)
            .ok()
    }
}

/// `tauri signer` wraps minisign's text files in base64.
fn decode_text(base64: &str) -> Option<String> {
    let bytes = BASE64_STANDARD.decode(base64.trim()).ok()?;
    String::from_utf8(bytes).ok()
}

#[cfg(test)]
pub mod testing {
    use std::collections::HashMap;

    use base64::{Engine, prelude::BASE64_STANDARD};
    use minisign::{KeyAlgorithm, KeyPair};
    use minisign_verify::PublicKey;

    use super::{BUILD_INFO, BuildInfo, Payload, Signed, Verifier};

    pub const NATIVE_LEVEL: u32 = 3;

    pub struct Signer(KeyPair);

    impl Signer {
        pub fn new() -> Self {
            Self(KeyPair::generate_unencrypted_keypair(KeyAlgorithm::Ed25519).unwrap())
        }

        pub fn verifier(&self) -> Verifier {
            Verifier {
                native_level: NATIVE_LEVEL,
                key: Some(PublicKey::from_base64(&self.0.pk.to_base64()).unwrap()),
            }
        }

        pub fn release(built_at: u64) -> BuildInfo {
            BuildInfo {
                built_at,
                native_changed_at: built_at,
                native_level: NATIVE_LEVEL,
                preview: None,
            }
        }

        pub fn preview(built_at: u64, number: u32) -> BuildInfo {
            BuildInfo {
                preview: Some(number),
                ..Self::release(built_at)
            }
        }

        pub fn sign(&self, info: &BuildInfo) -> String {
            self.sign_files(&[
                ("/index.html", "<!doctype html>"),
                (BUILD_INFO, &serde_json::to_string(info).unwrap()),
            ])
        }

        pub fn sign_files(&self, files: &[(&str, &str)]) -> String {
            let files: HashMap<_, _> = files
                .iter()
                .map(|(path, content)| ((*path).to_owned(), BASE64_STANDARD.encode(content)))
                .collect();
            let payload = serde_json::to_string(&Payload { files }).unwrap();
            let signature =
                minisign::sign(None, &self.0.sk, payload.as_bytes(), None, None).unwrap();
            serde_json::to_string(&Signed {
                payload,
                signature: BASE64_STANDARD.encode(signature.into_string()),
            })
            .unwrap()
        }
    }
}

#[cfg(test)]
mod tests {
    use super::{
        BuildInfo, Rejected, Verifier,
        testing::{NATIVE_LEVEL, Signer},
    };

    #[test]
    fn opens_a_signed_build() {
        let signer = Signer::new();
        let bundle = signer
            .verifier()
            .open(&signer.sign(&Signer::preview(20, 12)))
            .unwrap();

        assert_eq!(bundle.info, Signer::preview(20, 12));
        assert_eq!(
            bundle.file("/index.html"),
            Some("<!doctype html>".as_bytes())
        );
        assert_eq!(bundle.file("/missing.js"), None);
    }

    #[test]
    fn refuses_another_key() {
        let signed = Signer::new().sign(&Signer::release(20));
        assert_eq!(
            Signer::new().verifier().open(&signed).unwrap_err(),
            Rejected::BadSignature
        );
    }

    #[test]
    fn refuses_a_changed_build() {
        let signer = Signer::new();
        let changed = signer
            .sign(&Signer::release(20))
            .replace("index.html", "other.html");
        assert_eq!(
            signer.verifier().open(&changed).unwrap_err(),
            Rejected::BadSignature
        );
    }

    #[test]
    fn refuses_everything_without_a_key() {
        let signed = Signer::new().sign(&Signer::release(20));
        let verifier = Verifier {
            native_level: NATIVE_LEVEL,
            key: None,
        };
        assert_eq!(verifier.open(&signed).unwrap_err(), Rejected::BadSignature);
    }

    #[test]
    fn refuses_a_build_that_needs_a_newer_apk() {
        let signer = Signer::new();
        let info = BuildInfo {
            native_level: NATIVE_LEVEL + 1,
            ..Signer::release(20)
        };
        assert_eq!(
            signer.verifier().open(&signer.sign(&info)).unwrap_err(),
            Rejected::NeedsNewApp
        );
    }

    #[test]
    fn refuses_a_build_without_a_page_or_a_description() {
        let signer = Signer::new();
        for files in [
            [(
                "/build.json",
                r#"{"builtAt":1,"nativeChangedAt":1,"nativeLevel":1}"#,
            )],
            [("/index.html", "<!doctype html>")],
        ] {
            assert_eq!(
                signer
                    .verifier()
                    .open(&signer.sign_files(&files))
                    .unwrap_err(),
                Rejected::Unreadable
            );
        }
    }

    #[test]
    fn this_apk_has_a_native_level() {
        assert!(Verifier::of_this_apk().native_level > 0);
    }
}
