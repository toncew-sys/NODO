use eframe::egui;

#[derive(Default)]
pub struct SettingsState {
    pub dark_mode: bool,
    pub animations: bool,
    pub compact_taskbar: bool,
    pub startup_apps: bool,
}

pub fn show(ctx: &egui::Context, open: &mut bool, state: &mut SettingsState) {
    egui::Window::new("NODO Settings").open(open).default_size([460.0, 360.0]).show(ctx, |ui| {
        ui.heading("Personalización");
        ui.checkbox(&mut state.dark_mode, "Tema oscuro de NODO");
        ui.checkbox(&mut state.animations, "Animaciones de interfaz");
        ui.checkbox(&mut state.compact_taskbar, "Barra de tareas compacta");
        ui.separator();
        ui.heading("Sistema");
        ui.checkbox(&mut state.startup_apps, "Iniciar aplicaciones NODO al entrar (preferencia)");
        ui.label("Los cambios de esta etapa son preferencias locales de la sesión.");
    });
}
