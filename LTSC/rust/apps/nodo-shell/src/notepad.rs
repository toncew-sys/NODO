use eframe::egui;

pub fn show(ctx: &egui::Context, open: &mut bool, text: &mut String, status: &mut String) {
    egui::Window::new("NODO Notepad").open(open).default_size([620.0, 460.0]).show(ctx, |ui| {
        ui.horizontal(|ui| {
            if ui.button("Limpiar").clicked() { text.clear(); }
            if ui.button("Guardar como…").clicked() {
                *status = "Guardado aún no integrado: se añadirá un diálogo de archivos seguro.".into();
            }
            ui.label(format!("{} caracteres", text.chars().count()));
        });
        ui.separator();
        ui.add(egui::TextEdit::multiline(text).desired_width(f32::INFINITY).desired_rows(20));
    });
}
