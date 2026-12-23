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
    /// The name of the preview it is, or nothing for a release.
    pub preview: Option<String>,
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

/// The branch of a pull request can read the preview key, but not the release key.
pub struct Verifier {
    pub native_level: u32,
    release_key: Option<PublicKey>,
    preview_key: Option<PublicKey>,
}

impl Verifier {
    /// Without a key in its file, every downloaded build of that kind is refused.
    pub fn of_this_apk() -> Self {
        Self {
            native_level: include_str!("../../native-level.txt")
                .trim()
                .parse()
                .expect("native-level.txt holds a whole number"),
            release_key: decode_key(include_str!("../../releases.pub")),
            preview_key: decode_key(include_str!("../../previews.pub")),
        }
    }

    pub fn open(&self, signed: &str) -> Result<Bundle, Rejected> {
        let signed: Signed = serde_json::from_str(signed).map_err(|_| Rejected::Unreadable)?;
        let is_preview = if signed.is_by(self.release_key.as_ref()) {
            false
        } else if signed.is_by(self.preview_key.as_ref()) {
            true
        } else {
            return Err(Rejected::BadSignature);
        };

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
        if info.preview.is_some() != is_preview {
            return Err(Rejected::BadSignature);
        }
        if info.native_level > self.native_level {
            return Err(Rejected::NeedsNewApp);
        }
        Ok(Bundle { info, files })
    }
}

impl Signed {
    fn is_by(&self, key: Option<&PublicKey>) -> bool {
        let signature = decode_text(&self.signature).and_then(|text| Signature::decode(&text).ok());
        key.zip(signature).is_some_and(|(key, signature)| {
            key.verify(self.payload.as_bytes(), &signature, false)
                .is_ok()
        })
    }
}

fn decode_key(file: &str) -> Option<PublicKey> {
    PublicKey::decode(&decode_text(file)?).ok()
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

    pub struct Signer {
        release: KeyPair,
        preview: KeyPair,
    }

    impl Signer {
        pub fn new() -> Self {
            let key = || KeyPair::generate_unencrypted_keypair(KeyAlgorithm::Ed25519).unwrap();
            Self {
                release: key(),
                preview: key(),
            }
        }

        pub fn verifier(&self) -> Verifier {
            let public = |key: &KeyPair| PublicKey::from_base64(&key.pk.to_base64()).ok();
            Verifier {
                native_level: NATIVE_LEVEL,
                release_key: public(&self.release),
                preview_key: public(&self.preview),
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

        pub fn preview(built_at: u64, name: &str) -> BuildInfo {
            BuildInfo {
                preview: Some(name.to_owned()),
                ..Self::release(built_at)
            }
        }

        pub fn sign(&self, info: &BuildInfo) -> String {
            let key = match &info.preview {
                None => &self.release,
                Some(_) => &self.preview,
            };
            Self::sign_info(key, info)
        }

        pub fn sign_with_the_other_key(&self, info: &BuildInfo) -> String {
            let key = match &info.preview {
                None => &self.preview,
                Some(_) => &self.release,
            };
            Self::sign_info(key, info)
        }

        pub fn sign_release_files(&self, files: &[(&str, &str)]) -> String {
            Self::sign_files(&self.release, files)
        }

        fn sign_info(key: &KeyPair, info: &BuildInfo) -> String {
            Self::sign_files(
                key,
                &[
                    ("/index.html", "<!doctype html>"),
                    (BUILD_INFO, &serde_json::to_string(info).unwrap()),
                ],
            )
        }

        fn sign_files(key: &KeyPair, files: &[(&str, &str)]) -> String {
            let files: HashMap<_, _> = files
                .iter()
                .map(|(path, content)| ((*path).to_owned(), BASE64_STANDARD.encode(content)))
                .collect();
            let payload = serde_json::to_string(&Payload { files }).unwrap();
            let signature = minisign::sign(None, &key.sk, payload.as_bytes(), None, None).unwrap();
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
            .open(&signer.sign(&Signer::preview(20, "fix-timer")))
            .unwrap();

        assert_eq!(bundle.info, Signer::preview(20, "fix-timer"));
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
    fn refuses_a_release_signed_as_a_preview_and_the_other_way_round() {
        let signer = Signer::new();
        for info in [Signer::release(20), Signer::preview(20, "fix-timer")] {
            assert_eq!(
                signer
                    .verifier()
                    .open(&signer.sign_with_the_other_key(&info))
                    .unwrap_err(),
                Rejected::BadSignature
            );
        }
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
            release_key: None,
            preview_key: None,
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
                    .open(&signer.sign_release_files(&files))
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
