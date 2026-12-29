use eframe::egui;
use std::{fs, path::Path};

pub fn show(ctx: &egui::Context, open: &mut bool, path_text: &mut String, status: &mut String) {
    egui::Window::new("NODO Explorer").open(open).default_size([680.0, 440.0]).show(ctx, |ui| {
        ui.horizontal(|ui| {
            ui.label("Ruta");
            ui.text_edit_singleline(path_text);
            if ui.button("Abrir").clicked() {
                if !Path::new(path_text).is_dir() { *status = "La ruta no existe o no es una carpeta.".into(); }
            }
        });
        ui.separator();
        match fs::read_dir(Path::new(path_text)) {
            Ok(items) => {
                egui::ScrollArea::vertical().show(ui, |ui| {
                    for item in items.flatten() {
                        let name = item.file_name().to_string_lossy().into_owned();
                        let is_dir = item.file_type().map(|t| t.is_dir()).unwrap_or(false);
                        let label = if is_dir { format!("📁  {name}") } else { format!("📄  {name}") };
                        if ui.selectable_label(false, label).double_clicked() && is_dir {
                            *path_text = item.path().to_string_lossy().into_owned();
                        }
                    }
                });
            }
            Err(e) => { ui.label(format!("No se pudo leer la carpeta: {e}")); }
        }
    });
}
