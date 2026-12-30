#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod calculator;
mod control_center;
mod explorer;
mod notepad;
mod notifications;
mod settings;
mod task_manager;

use eframe::egui;
use std::env;

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let options = eframe::NativeOptions {
        renderer: eframe::Renderer::Glow,
        viewport: egui::ViewportBuilder::default()
            .with_title("NODO OS")
            .with_inner_size([1180.0, 760.0])
            .with_min_inner_size([800.0, 560.0]),
        ..Default::default()
    };

    egui_backend_selector::run_app(
        "NODO OS",
        options,
        |_ctx, _storage| NodoShell::default(),
    )
}

struct NodoShell {
    start_open: bool,
    search: String,
    status: String,
    explorer_open: bool,
    explorer_path: String,
    settings_open: bool,
    settings: settings::SettingsState,
    control_open: bool,
    controls: control_center::ControlState,
    notepad_open: bool,
    notepad_text: String,
    calculator_open: bool,
    calculator: calculator::CalculatorState,
    task_manager_open: bool,
    process_output: String,
    notifications_open: bool,
}

impl Default for NodoShell {
    fn default() -> Self {
        Self {
            start_open: false,
            search: String::new(),
            status: String::new(),
            explorer_open: false,
            explorer_path: env::var("USERPROFILE")
                .or_else(|_| env::var("HOME"))
                .unwrap_or_else(|_| ".".into()),
            settings_open: false,
            settings: settings::SettingsState::default(),
            control_open: false,
            controls: control_center::ControlState::default(),
            notepad_open: false,
            notepad_text: String::new(),
            calculator_open: false,
            calculator: calculator::CalculatorState::default(),
            task_manager_open: false,
            process_output: String::new(),
            notifications_open: false,
        }
    }
}

impl NodoShell {
    fn open_app(&mut self, app: &str) {
        match app {
            "explorer" => self.explorer_open = true,
            "settings" => self.settings_open = true,
            "control" => self.control_open = true,
            "notepad" => self.notepad_open = true,
            "calculator" => self.calculator_open = true,
            "tasks" => self.task_manager_open = true,
            "notifications" => self.notifications_open = true,
            _ => self.status = "Aplicación no disponible.".into(),
        }
        self.start_open = false;
    }

    fn app_button(ui: &mut egui::Ui, label: &str, app: &str, clicked: &mut Option<String>) {
        if ui.button(label).clicked() {
            *clicked = Some(app.to_owned());
        }
    }
}

impl egui_backend_selector::App for NodoShell {
    fn ui(
        &mut self,
        ui: &mut egui::Ui,
        backend: egui_backend_selector::BackendInterop<'_>,
    ) {
        // Clone the context so auxiliary windows can use it while the root Ui
        // remains available to both the accelerated and CPU software backends.
        let ctx = ui.ctx().clone();
        // NODO uses a restrained charcoal palette; keep the prototype inside
        // a normal window until shell-replacement and recovery tests pass.
        let mut visuals = egui::Visuals::dark();
        visuals.window_fill = egui::Color32::from_rgb(17, 18, 20);
        visuals.panel_fill = egui::Color32::from_rgb(12, 13, 15);
        visuals.extreme_bg_color = egui::Color32::from_rgb(8, 9, 11);
        visuals.faint_bg_color = egui::Color32::from_rgb(24, 25, 28);
        visuals.widgets.noninteractive.bg_fill = egui::Color32::from_rgb(20, 21, 24);
        visuals.widgets.inactive.bg_fill = egui::Color32::from_rgb(29, 30, 34);
        visuals.widgets.hovered.bg_fill = egui::Color32::from_rgb(43, 44, 49);
        visuals.widgets.active.bg_fill = egui::Color32::from_rgb(55, 56, 62);
        visuals.selection.bg_fill = egui::Color32::from_rgb(75, 77, 84);
        ctx.set_visuals(visuals);

        let mut launch: Option<String> = None;

        egui::Panel::bottom("nodo_taskbar")
            .frame(
                egui::Frame::default()
                    .fill(egui::Color32::from_rgb(17, 18, 21))
                    .stroke(egui::Stroke::new(1.0, egui::Color32::from_rgb(38, 39, 43)))
                    .inner_margin(egui::Margin::symmetric(12, 8)),
            )
            .show_inside(ui, |ui| {
                ui.horizontal(|ui| {
                    let group_width = 540.0;
                    let spacer = ((ui.available_width() - group_width) / 2.0).max(0.0);
                    ui.add_space(spacer);

                    let logo = egui::Button::new(
                        egui::RichText::new("N")
                            .size(18.0)
                            .strong()
                            .color(egui::Color32::from_rgb(225, 226, 230)),
                    )
                    .min_size(egui::vec2(38.0, 34.0));
                    if ui.add(logo).on_hover_text("Inicio de NODO").clicked() {
                        self.start_open = !self.start_open;
                    }

                    ui.separator();
                    Self::app_button(ui, "Archivos", "explorer", &mut launch);
                    Self::app_button(ui, "Notas", "notepad", &mut launch);
                    Self::app_button(ui, "Cálculo", "calculator", &mut launch);
                    Self::app_button(ui, "Control", "control", &mut launch);
                    Self::app_button(ui, "Procesos", "tasks", &mut launch);

                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        if ui.button("Ajustes").on_hover_text("Configuración").clicked() {
                            self.settings_open = true;
                        }
                        if ui.button("Avisos").on_hover_text("Notificaciones").clicked() {
                            self.notifications_open = true;
                        }
                    });
                });
            });


        egui::CentralPanel::default()
            .frame(egui::Frame::default().fill(egui::Color32::from_rgb(10, 11, 13)))
            .show_inside(ui, |ui| {
                ui.vertical_centered(|ui| {
                    ui.add_space(76.0);
                    ui.heading(
                        egui::RichText::new("N")
                            .size(64.0)
                            .strong()
                            .color(egui::Color32::from_rgb(205, 207, 212)),
                    );
                    ui.heading(
                        egui::RichText::new("NODO")
                            .size(32.0)
                            .strong()
                            .color(egui::Color32::from_rgb(235, 236, 239)),
                    );
                    ui.label(
                        egui::RichText::new("Un sistema. Tu espacio.")
                            .size(17.0)
                            .color(egui::Color32::from_rgb(145, 147, 153)),
                    );
                    ui.add_space(14.0);
                    ui.label(
                        egui::RichText::new(format!("NODO OS LTSC  ·  Escritorio en desarrollo  ·  Render: {}", backend.backend_name()))
                            .color(egui::Color32::from_rgb(105, 107, 114)),
                    );
                    ui.add_space(30.0);
                    ui.horizontal_wrapped(|ui| {
                        Self::app_button(ui, "Archivos", "explorer", &mut launch);
                        Self::app_button(ui, "Configuración", "settings", &mut launch);
                        Self::app_button(ui, "Centro de control", "control", &mut launch);
                        Self::app_button(ui, "Notas", "notepad", &mut launch);
                        Self::app_button(ui, "Calculadora", "calculator", &mut launch);
                        Self::app_button(ui, "Procesos", "tasks", &mut launch);
                    });
                });
            });

        if self.start_open {
            egui::Window::new("NODO · Inicio")
                .id(egui::Id::new("nodo_start_menu"))
                .collapsible(false)
                .resizable(false)
                .default_pos(egui::pos2(16.0, 245.0))
                .show(&ctx, |ui| {
                    ui.set_min_width(310.0);
                    ui.heading("Inicio");
                    ui.label("Busca o abre una aplicación.");
                    ui.add_space(8.0);
                    ui.text_edit_singleline(&mut self.search);
                    ui.separator();
                    let apps = [
                        ("Explorador de archivos", "explorer"),
                        ("Configuración", "settings"),
                        ("Centro de control", "control"),
                        ("Bloc de notas", "notepad"),
                        ("Calculadora", "calculator"),
                        ("Administrador de tareas", "tasks"),
                        ("Notificaciones", "notifications"),
                    ];
                    for (label, app) in apps {
                        if self.search.is_empty()
                            || label.to_lowercase().contains(&self.search.to_lowercase())
                        {
                            if ui.button(label).clicked() {
                                launch = Some(app.into());
                            }
                        }
                    }
                    if ui.button("Cerrar").clicked() {
                        self.start_open = false;
                    }
                });
        }

        if let Some(app) = launch {
            self.open_app(&app);
        }

        explorer::show(ctx, &mut self.explorer_open, &mut self.explorer_path, &mut self.status);
        settings::show(ctx, &mut self.settings_open, &mut self.settings);
        control_center::show(ctx, &mut self.control_open, &mut self.controls);
        notepad::show(ctx, &mut self.notepad_open, &mut self.notepad_text, &mut self.status);
        calculator::show(ctx, &mut self.calculator_open, &mut self.calculator);
        task_manager::show(ctx, &mut self.task_manager_open, &mut self.process_output);
        notifications::show(ctx, &mut self.notifications_open, &self.status);

        if !self.status.is_empty() {
            egui::Area::new(egui::Id::new("nodo_status"))
                .anchor(egui::Align2::LEFT_BOTTOM, egui::vec2(16.0, -58.0))
                .show(&ctx, |ui| {
                    ui.label(&self.status);
                });
        }
    }
}
