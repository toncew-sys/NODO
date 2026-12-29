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

fn main() -> eframe::Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_title("NODO OS")
            .with_inner_size([1180.0, 760.0])
            .with_min_inner_size([800.0, 560.0]),
        ..Default::default()
    };

    eframe::run_native(
        "NODO OS",
        options,
        Box::new(|_cc| Ok(Box::<NodoShell>::default())),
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

impl eframe::App for NodoShell {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        let mut launch: Option<String> = None;

        egui::CentralPanel::default()
            .frame(egui::Frame::default().fill(egui::Color32::from_rgb(13, 17, 26)))
            .show(ctx, |ui| {
                ui.vertical_centered(|ui| {
                    ui.add_space(76.0);
                    ui.heading(
                        egui::RichText::new("NODO")
                            .size(58.0)
                            .strong()
                            .color(egui::Color32::from_rgb(235, 240, 250)),
                    );
                    ui.label(
                        egui::RichText::new("Un sistema. Tu espacio.")
                            .size(19.0)
                            .color(egui::Color32::from_rgb(145, 160, 185)),
                    );
                    ui.add_space(16.0);
                    ui.label(
                        egui::RichText::new("NODO OS LTSC · Escritorio en desarrollo")
                            .color(egui::Color32::from_rgb(105, 125, 155)),
                    );
                    ui.add_space(30.0);
                    ui.horizontal_wrapped(|ui| {
                        Self::app_button(ui, "📁 Archivos", "explorer", &mut launch);
                        Self::app_button(ui, "⚙ Configuración", "settings", &mut launch);
                        Self::app_button(ui, "▦ Centro de control", "control", &mut launch);
                        Self::app_button(ui, "✎ Bloc de notas", "notepad", &mut launch);
                        Self::app_button(ui, "▣ Calculadora", "calculator", &mut launch);
                        Self::app_button(ui, "▤ Administrador", "tasks", &mut launch);
                    });
                });
            });

        egui::TopBottomPanel::bottom("nodo_taskbar")
            .frame(
                egui::Frame::default()
                    .fill(egui::Color32::from_rgb(20, 24, 34))
                    .inner_margin(egui::Margin::symmetric(16, 9)),
            )
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    if ui.button(egui::RichText::new("◆ NODO").strong()).clicked() {
                        self.start_open = !self.start_open;
                    }
                    ui.separator();
                    Self::app_button(ui, "Archivos", "explorer", &mut launch);
                    Self::app_button(ui, "Notas", "notepad", &mut launch);
                    Self::app_button(ui, "Calculadora", "calculator", &mut launch);
                    Self::app_button(ui, "Control", "control", &mut launch);
                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        if ui.button("◉").on_hover_text("Notificaciones").clicked() {
                            self.notifications_open = true;
                        }
                        if ui.button("⚙").on_hover_text("Configuración").clicked() {
                            self.settings_open = true;
                        }
                        ui.label("NODO OS · LTSC");
                    });
                });
            });

        if self.start_open {
            egui::Window::new("Inicio")
                .id(egui::Id::new("nodo_start_menu"))
                .collapsible(false)
                .resizable(false)
                .default_pos(egui::pos2(16.0, 245.0))
                .show(ctx, |ui| {
                    ui.set_min_width(310.0);
                    ui.heading("Buenas.");
                    ui.label("¿Qué quieres abrir?");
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
                    if ui.button("Cerrar menú").clicked() {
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
                .show(ctx, |ui| {
                    ui.label(&self.status);
                });
        }
    }
}
