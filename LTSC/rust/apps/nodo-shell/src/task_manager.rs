use eframe::egui;
use std::process::Command;

pub fn show(ctx: &egui::Context, open: &mut bool, output: &mut String) {
    egui::Window::new("NODO Task Manager").open(open).default_size([560.0, 380.0]).show(ctx, |ui| {
        ui.label("Procesos del sistema");
        if ui.button("Actualizar lista").clicked() {
            #[cfg(windows)]
            let result = Command::new("tasklist").output();
            #[cfg(not(windows))]
            let result: std::io::Result<std::process::Output> = Command::new("ps").args(["-e"]).output();
            *output = match result {
                Ok(out) => String::from_utf8_lossy(&out.stdout).into_owned(),
                Err(e) => format!("No se pudo consultar procesos: {e}"),
            };
        }
        ui.separator();
        egui::ScrollArea::vertical().show(ui, |ui| {
            ui.add(egui::TextEdit::multiline(output).desired_width(f32::INFINITY).desired_rows(16).interactive(false));
        });
        ui.label("Esta versión solo consulta procesos; no permite finalizar tareas.");
    });
}
