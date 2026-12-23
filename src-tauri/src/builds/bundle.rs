//! A whole web app in one signed file, made by `.cloudflare/signed-build.ts`.
//!
//! Tauri signs its own updates with minisign, a small tool for signing files, and
//! so does this. The app holds only the public keys. They can check a signature,
//! but not make one.

use std::{
    collections::HashMap,
    io::{Cursor, Read},
};

use base64::{Engine, prelude::BASE64_STANDARD};
use minisign_verify::{PublicKey, Signature};
use serde::{Deserialize, Serialize};
use zip::ZipArchive;

pub const BUILD_INFO: &str = "/build.json";

/// What `vite.config.ts` writes about each build. Times are seconds since 1970.
#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BuildInfo {
    pub commit: String,
    pub built_at: u64,
    /// The last commit that changed something in `src-tauri`.
    pub native_commit: String,
    pub native_changed_at: u64,
    /// `NATIVE_API_VERSION` when it was built.
    pub native_api_version: u32,
    /// The pull request it was built from, or nothing for main.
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

    fn unzip(zip: &[u8]) -> Option<Self> {
        let mut zip = ZipArchive::new(Cursor::new(zip)).ok()?;
        let mut files = HashMap::new();
        for index in 0..zip.len() {
            let mut file = zip.by_index(index).ok()?;
            let path = format!("/{}", file.name().ok()?);
            let mut content = Vec::new();
            file.read_to_end(&mut content).ok()?;
            files.insert(path, content);
        }
        let info = serde_json::from_slice(files.get(BUILD_INFO)?).ok()?;
        Some(Self { info, files })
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
    NoStorage,
}

/// The signature comes on a line before the zip, so that nothing is unzipped
/// before it is checked.
struct Signed<'a> {
    signature: Signature,
    zip: &'a [u8],
}

/// Tells who signed a bundle. Only main can sign with the release key; any branch
/// can sign with the preview key.
pub struct Verifier {
    release_pub_key: PublicKey,
    preview_pub_key: PublicKey,
}

impl Verifier {
    pub fn of_this_apk() -> Self {
        let decode = |file| decode_key(file).expect("the .pub files hold public keys");
        Self {
            release_pub_key: decode(include_str!("../../releases.pub")),
            preview_pub_key: decode(include_str!("../../previews.pub")),
        }
    }

    pub fn open(&self, signed: &[u8]) -> Result<Bundle, Rejected> {
        let signed = Signed::split(signed).ok_or(Rejected::Unreadable)?;
        let is_release = signed.is_by(&self.release_pub_key);
        if !is_release && !signed.is_by(&self.preview_pub_key) {
            return Err(Rejected::BadSignature);
        }
        let bundle = Bundle::unzip(signed.zip).ok_or(Rejected::Unreadable)?;
        if bundle.info.preview.is_none() != is_release {
            return Err(Rejected::BadSignature);
        }
        Ok(bundle)
    }
}

impl<'a> Signed<'a> {
    fn split(signed: &'a [u8]) -> Option<Self> {
        let end = signed.iter().position(|&byte| byte == b'\n')?;
        let line = str::from_utf8(&signed[..end]).ok()?;
        Some(Self {
            signature: Signature::decode(&decode_text(line)?).ok()?,
            zip: &signed[end + 1..],
        })
    }

    fn is_by(&self, key: &PublicKey) -> bool {
        key.verify(self.zip, &self.signature, false).is_ok()
    }
}

fn decode_key(file: &str) -> Option<PublicKey> {
    PublicKey::decode(&decode_text(file)?).ok()
}

/// `tauri signer` writes its keys and signatures as text in base64.
fn decode_text(base64: &str) -> Option<String> {
    let bytes = BASE64_STANDARD.decode(base64.trim()).ok()?;
    String::from_utf8(bytes).ok()
}

#[cfg(test)]
pub mod testing {
    use std::io::{Cursor, Write};

    use base64::{Engine, prelude::BASE64_STANDARD};
    use minisign::{KeyAlgorithm, KeyPair};
    use minisign_verify::PublicKey;
    use zip::{ZipWriter, write::SimpleFileOptions};

    use super::{BuildInfo, Verifier};

    pub struct Signer {
        pub release_key: KeyPair,
        pub preview_key: KeyPair,
    }

    impl Signer {
        pub fn new() -> Self {
            let new_key = || KeyPair::generate_unencrypted_keypair(KeyAlgorithm::Ed25519).unwrap();
            Self {
                release_key: new_key(),
                preview_key: new_key(),
            }
        }

        pub fn verifier(&self) -> Verifier {
            let public = |key: &KeyPair| PublicKey::from_base64(&key.pk.to_base64()).unwrap();
            Verifier {
                release_pub_key: public(&self.release_key),
                preview_pub_key: public(&self.preview_key),
            }
        }

        pub fn sign(&self, info: &BuildInfo) -> Vec<u8> {
            let key = match info.preview {
                None => &self.release_key,
                Some(_) => &self.preview_key,
            };
            sign_with(key, info)
        }
    }

    pub fn sign_with(key: &KeyPair, info: &BuildInfo) -> Vec<u8> {
        let info = serde_json::to_string(info).unwrap();
        let mut zip = ZipWriter::new(Cursor::new(Vec::new()));
        for (path, content) in [("index.html", "<!doctype html>"), ("build.json", &info)] {
            zip.start_file(path, SimpleFileOptions::default()).unwrap();
            zip.write_all(content.as_bytes()).unwrap();
        }
        sign_bytes(key, &zip.finish().unwrap().into_inner())
    }

    pub fn sign_bytes(key: &KeyPair, bytes: &[u8]) -> Vec<u8> {
        let signature = minisign::sign(None, &key.sk, bytes, None, None).unwrap();
        let line = BASE64_STANDARD.encode(signature.into_string()) + "\n";
        [line.as_bytes(), bytes].concat()
    }

    pub fn release(built_at: u64) -> BuildInfo {
        BuildInfo {
            built_at,
            ..BuildInfo::default()
        }
    }

    pub fn preview(built_at: u64, name: &str) -> BuildInfo {
        BuildInfo {
            preview: Some(name.to_owned()),
            ..release(built_at)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::{
        Rejected, Verifier,
        testing::{Signer, preview, release, sign_bytes, sign_with},
    };

    #[test]
    fn opens_a_signed_build() {
        let signer = Signer::new();
        let info = preview(20, "fix-timer");
        let bundle = signer.verifier().open(&signer.sign(&info)).unwrap();

        assert_eq!(bundle.info, info);
        assert_eq!(bundle.file("/index.html"), Some(&b"<!doctype html>"[..]));
        assert_eq!(bundle.file("/missing.js"), None);
    }

    #[test]
    fn refuses_a_build_that_was_changed_or_signed_with_the_wrong_key() {
        let signer = Signer::new();
        let mut changed = signer.sign(&release(20));
        *changed.last_mut().unwrap() ^= 1;
        for bad in [
            changed,
            Signer::new().sign(&release(20)),
            sign_with(&signer.preview_key, &release(20)),
            sign_with(&signer.release_key, &preview(20, "fix-timer")),
        ] {
            let result = signer.verifier().open(&bad);
            assert_eq!(result.unwrap_err(), Rejected::BadSignature);
        }
    }

    #[test]
    fn cannot_read_what_is_not_a_signed_zip() {
        let signer = Signer::new();
        for bad in [
            b"<!doctype html>".to_vec(),
            sign_bytes(&signer.release_key, b"not a zip"),
        ] {
            let result = signer.verifier().open(&bad);
            assert_eq!(result.unwrap_err(), Rejected::Unreadable);
        }
    }

    #[test]
    fn this_apk_has_its_public_keys() {
        Verifier::of_this_apk();
    }
}
