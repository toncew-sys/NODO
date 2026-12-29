use eframe::egui;

pub fn show(ctx: &egui::Context, open: &mut bool, latest: &str) {
    egui::Window::new("NODO Notifications").open(open).default_size([360.0, 180.0]).show(ctx, |ui| {
        ui.heading("Notificaciones");
        if latest.is_empty() { ui.label("No hay notificaciones nuevas."); }
        else { ui.label(latest); }
        ui.label("El centro de notificaciones nativo se integrará en una fase posterior.");
    });
}
