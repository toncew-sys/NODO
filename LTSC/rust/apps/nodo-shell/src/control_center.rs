use eframe::egui;

#[derive(Default)]
pub struct ControlState {
    pub night_light: bool,
    pub do_not_disturb: bool,
    pub battery_saver: bool,
    pub wifi_panel: bool,
}

pub fn show(ctx: &egui::Context, open: &mut bool, state: &mut ControlState) {
    egui::Window::new("NODO Control Center").open(open).default_size([390.0, 300.0]).show(ctx, |ui| {
        ui.heading("Ajustes rápidos");
        ui.toggle_value(&mut state.wifi_panel, "Wi-Fi (panel informativo)");
        ui.toggle_value(&mut state.night_light, "Luz nocturna (preferencia)");
        ui.toggle_value(&mut state.do_not_disturb, "No molestar");
        ui.toggle_value(&mut state.battery_saver, "Ahorro de energía (preferencia)");
        ui.separator();
        ui.label("La integración con servicios de Windows se añadirá después de validar cada control.");
    });
}
