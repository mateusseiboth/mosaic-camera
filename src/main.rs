mod bridge;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};

/// Set when we re-executed ourselves under `libcamerify`.
pub const LIBCAMERIFY_MARK: &str = "MOSAIC_CAMERA_LIBCAMERIFY";

/// Phones like the Xiaomi lisa expose their cameras only through libcamera
/// (soft ISP); QtMultimedia talks V4L2. libcamera's V4L2 compatibility layer
/// (`libcamerify`, an LD_PRELOAD wrapper) bridges the two: re-run ourselves
/// under it when it's installed. MOSAIC_CAMERA_NO_LIBCAMERIFY=1 turns it off.
fn maybe_reexec_under_libcamerify() {
    use std::os::unix::process::CommandExt;
    if std::env::var_os(LIBCAMERIFY_MARK).is_some()
        || std::env::var("MOSAIC_CAMERA_DEMO").as_deref() == Ok("1")
        || std::env::var("MOSAIC_CAMERA_NO_LIBCAMERIFY").as_deref() == Ok("1")
    {
        return;
    }
    let Some(wrapper) = ["/usr/bin/libcamerify", "/usr/local/bin/libcamerify"]
        .into_iter()
        .find(|p| std::path::Path::new(p).exists())
    else {
        return;
    };
    let Ok(me) = std::env::current_exe() else { return };
    let err = std::process::Command::new(wrapper)
        .arg(me)
        .args(std::env::args_os().skip(1))
        .env(LIBCAMERIFY_MARK, "1")
        .exec();
    eprintln!("mosaic-camera: couldn't run under {wrapper}: {err}");
}

fn main() {
    maybe_reexec_under_libcamerify();
    // Lets the shared Theme re-read ~/.config/mosaic/theme.ini (live accent changes).
    // SAFETY: set before any other thread starts.
    unsafe { std::env::set_var("QML_XHR_ALLOW_FILE_READ", "1") };
    let mut app = QGuiApplication::new();
    let mut engine = QQmlApplicationEngine::new();

    if let Some(app) = app.as_mut() {
        app.set_application_name(&QString::from("mosaic-camera"));
    }
    bridge::qobject::set_desktop_file_name(&QString::from("org.mosaic.Camera"));
    if let Some(mut engine) = engine.as_mut() {
        engine.as_mut().add_import_path(&QString::from(controls_path().as_str()));
        engine.load(&QUrl::from("qrc:/qt/qml/Mosaic/Camera/qml/Main.qml"));
    }
    if let Some(app) = app.as_mut() {
        std::process::exit(app.exec());
    }
}

/// Where the shared `Mosaic.Controls` QML module lives: $MOSAIC_QML_PATH,
/// a mosaic-controls checkout next to this one (development), or the
/// installed copy.
fn controls_path() -> String {
    if let Ok(p) = std::env::var("MOSAIC_QML_PATH") {
        return p;
    }
    let dev = concat!(env!("CARGO_MANIFEST_DIR"), "/../mosaic-controls/qml");
    if std::path::Path::new(dev).join("Mosaic/Controls/qmldir").exists() {
        return dev.to_string();
    }
    "/usr/share/mosaic/qml".to_string()
}
