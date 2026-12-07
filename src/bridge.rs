//! `CameraStore` QML element: where photos and videos go, the camera roll,
//! and which backend this run uses.

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;

        include!("app_id.h");
        fn set_desktop_file_name(name: &QString);
    }

    #[auto_cxx_name]
    extern "RustQt" {
        #[qobject]
        #[qml_element]
        /// MOSAIC_CAMERA_DEMO=1: a generated test image stands in for the camera.
        #[qproperty(bool, demo)]
        /// "qtmultimedia", "libcamerify" (QtMultimedia over libcamera's V4L2
        /// compatibility layer) or "demo".
        #[qproperty(QString, backend)]
        #[qproperty(QString, pictures_dir)]
        #[qproperty(QString, videos_dir)]
        /// JSON array of file:// URLs in the camera roll, newest first.
        #[qproperty(QString, photos_json)]
        type CameraStore = super::CameraStoreRust;

        /// Full path for a new photo called `stem` (e.g. "WP_20261207_02_10_33").
        #[qinvokable]
        fn photo_path(self: &CameraStore, stem: &QString) -> QString;
        /// Full path for a new video called `stem`.
        #[qinvokable]
        fn video_path(self: &CameraStore, stem: &QString) -> QString;
        /// Re-read the camera roll.
        #[qinvokable]
        fn refresh(self: Pin<&mut CameraStore>);
        /// Delete a photo (file:// URL or path) and refresh.
        #[qinvokable]
        fn remove(self: Pin<&mut CameraStore>, url: &QString);
    }

    impl cxx_qt::Initialize for CameraStore {}
}

use core::pin::Pin;
use std::path::{Path, PathBuf};

use cxx_qt_lib::QString;

#[derive(Default)]
pub struct CameraStoreRust {
    demo: bool,
    backend: QString,
    pictures_dir: QString,
    videos_dir: QString,
    photos_json: QString,
}

/// XDG user dir (`XDG_PICTURES_DIR` etc.) from ~/.config/user-dirs.dirs,
/// falling back to ~/<fallback>.
pub fn user_dir(key: &str, fallback: &str) -> PathBuf {
    let home = PathBuf::from(std::env::var("HOME").unwrap_or_default());
    let config = std::env::var("XDG_CONFIG_HOME").map(PathBuf::from).unwrap_or_else(|_| home.join(".config"));
    if let Ok(text) = std::fs::read_to_string(config.join("user-dirs.dirs")) {
        for line in text.lines() {
            if let Some(v) = line.strip_prefix(&format!("{key}=")) {
                let v = v.trim_matches('"').replace("$HOME", &home.to_string_lossy());
                return PathBuf::from(v);
            }
        }
    }
    home.join(fallback)
}

fn camera_dir(key: &str, fallback: &str) -> PathBuf {
    user_dir(key, fallback).join("Camera")
}

fn list_photos(dir: &Path) -> Vec<String> {
    let mut files: Vec<(std::time::SystemTime, PathBuf)> = std::fs::read_dir(dir)
        .into_iter()
        .flatten()
        .flatten()
        .map(|e| e.path())
        .filter(|p| {
            p.extension()
                .and_then(|e| e.to_str())
                .is_some_and(|e| matches!(e.to_ascii_lowercase().as_str(), "jpg" | "jpeg" | "png"))
        })
        .filter_map(|p| Some((std::fs::metadata(&p).ok()?.modified().ok()?, p)))
        .collect();
    files.sort_by(|a, b| b.0.cmp(&a.0));
    files.into_iter().map(|(_, p)| format!("file://{}", p.display())).collect()
}

impl cxx_qt::Initialize for qobject::CameraStore {
    fn initialize(mut self: Pin<&mut Self>) {
        let demo = std::env::var("MOSAIC_CAMERA_DEMO").as_deref() == Ok("1");
        let backend = if demo {
            "demo"
        } else if std::env::var_os(crate::LIBCAMERIFY_MARK).is_some() {
            "libcamerify"
        } else {
            "qtmultimedia"
        };
        self.as_mut().set_demo(demo);
        self.as_mut().set_backend(QString::from(backend));
        self.as_mut().set_pictures_dir(QString::from(camera_dir("XDG_PICTURES_DIR", "Pictures").to_string_lossy().as_ref()));
        self.as_mut().set_videos_dir(QString::from(camera_dir("XDG_VIDEOS_DIR", "Videos").to_string_lossy().as_ref()));
        self.refresh();
    }
}

impl qobject::CameraStore {
    fn new_path(dir: &str, stem: &QString, ext: &str) -> QString {
        let dir = PathBuf::from(dir);
        let _ = std::fs::create_dir_all(&dir);
        let stem: String = stem.to_string().chars().filter(|c| c.is_ascii_alphanumeric() || *c == '_').collect();
        let mut path = dir.join(format!("{stem}.{ext}"));
        // Two shots in the same second: add a counter.
        let mut n = 1;
        while path.exists() {
            path = dir.join(format!("{stem}_{n}.{ext}"));
            n += 1;
        }
        QString::from(path.to_string_lossy().as_ref())
    }

    fn photo_path(&self, stem: &QString) -> QString {
        Self::new_path(&self.pictures_dir.to_string(), stem, "jpg")
    }

    fn video_path(&self, stem: &QString) -> QString {
        Self::new_path(&self.videos_dir.to_string(), stem, "mp4")
    }

    fn refresh(mut self: Pin<&mut Self>) {
        let photos = list_photos(Path::new(&self.pictures_dir.to_string()));
        let json = serde_json::to_string(&photos).unwrap_or_else(|_| "[]".into());
        self.as_mut().set_photos_json(QString::from(&json));
    }

    fn remove(mut self: Pin<&mut Self>, url: &QString) {
        let s = url.to_string();
        let path = s.strip_prefix("file://").unwrap_or(&s);
        // Only ever delete inside the camera roll.
        if Path::new(path).starts_with(self.pictures_dir.to_string()) {
            let _ = std::fs::remove_file(path);
        }
        self.as_mut().refresh();
    }
}
