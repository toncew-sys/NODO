#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use eframe::egui;
use std::process::Command;

fn main() -> eframe::Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_title("NODO OS")
            .with_inner_size([1100.0, 700.0])
            .with_min_inner_size([760.0, 480.0]),
        ..Default::default()
    };

    eframe::run_native(
        "NODO OS",
        options,
        Box::new(|_cc| Ok(Box::<NodoShell>::default())),
    )
}

#[derive(Default)]
struct NodoShell {
    start_open: bool,
    search: String,
    status: String,
}

impl NodoShell {
    fn launch(&mut self, target: &str, label: &str) {
        #[cfg(windows)]
        let result = match target {
            "explorer" => Command::new("explorer.exe").spawn(),
            "notepad" => Command::new("notepad.exe").spawn(),
            "calc" => Command::new("calc.exe").spawn(),
            "terminal" => Command::new("wt.exe").spawn()
                .or_else(|_| Command::new("powershell.exe").spawn()),
            "settings" => Command::new("cmd").args(["/C", "start", "", "ms-settings:"]).spawn(),
            _ => Err(std::io::Error::new(std::io::ErrorKind::NotFound, "Aplicación desconocida")),
        };

        #[cfg(not(windows))]
        let result: std::io::Result<std::process::Child> =
            Err(std::io::Error::new(std::io::ErrorKind::Unsupported, "Disponible en Windows"));

        self.status = match result {
            Ok(_) => format!("Abriendo {label}…"),
            Err(error) => format!("No se pudo abrir {label}: {error}"),
        };
        self.start_open = false;
    }
}

impl eframe::App for NodoShell {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        let panel = egui::Frame::default()
            .fill(egui::Color32::from_rgb(20, 24, 34))
            .inner_margin(egui::Margin::symmetric(18, 10));

        egui::CentralPanel::default()
            .frame(egui::Frame::default().fill(egui::Color32::from_rgb(13, 17, 26)))
            .show(ctx, |ui| {
                ui.vertical_centered(|ui| {
                    ui.add_space(90.0);
                    ui.heading(egui::RichText::new("NODO").size(54.0).strong()
                        .color(egui::Color32::from_rgb(235, 240, 250)));
                    ui.label(egui::RichText::new("Un sistema. Tu espacio.")
                        .size(18.0).color(egui::Color32::from_rgb(145, 160, 185)));
                    ui.add_space(18.0);
                    ui.label(egui::RichText::new("Prototipo de escritorio — NODO OS LTSC")
                        .color(egui::Color32::from_rgb(105, 125, 155)));
                    ui.add_space(24.0);
                    ui.horizontal_wrapped(|ui| {
                        if ui.button("📁  Archivos").clicked() { self.launch("explorer", "Explorador"); }
                        if ui.button("⚙  Configuración").clicked() { self.launch("settings", "Configuración"); }
                        if ui.button("▣  Terminal").clicked() { self.launch("terminal", "Terminal"); }
                    });
                });
            });

        egui::TopBottomPanel::bottom("nodo_taskbar")
            .frame(panel)
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    if ui.button(egui::RichText::new("◆ NODO").strong()).clicked() {
                        self.start_open = !self.start_open;
                    }
                    ui.separator();
                    if ui.button("Archivos").clicked() { self.launch("explorer", "Explorador"); }
                    if ui.button("Bloc de notas").clicked() { self.launch("notepad", "Bloc de notas"); }
                    if ui.button("Calculadora").clicked() { self.launch("calc", "Calculadora"); }
                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        ui.label("NODO OS · LTSC");
                    });
                });
            });

        if self.start_open {
            egui::Window::new("Inicio")
                .id(egui::Id::new("nodo_start_menu"))
                .collapsible(false)
                .resizable(false)
                .default_pos(egui::pos2(18.0, 250.0))
                .show(ctx, |ui| {
                    ui.set_min_width(300.0);
                    ui.heading("Buenas.");
                    ui.label("¿Qué quieres abrir?");
                    ui.add_space(8.0);
                    ui.text_edit_singleline(&mut self.search);
                    ui.separator();
                    for (label, target) in [
                        ("Explorador de archivos", "explorer"),
                        ("Configuración", "settings"),
                        ("Terminal", "terminal"),
                        ("Bloc de notas", "notepad"),
                        ("Calculadora", "calc"),
                    ] {
                        if self.search.is_empty() || label.to_lowercase().contains(&self.search.to_lowercase()) {
                            if ui.button(label).clicked() { self.launch(target, label); }
                        }
                    }
                });
        }

        if !self.status.is_empty() {
            egui::Area::new(egui::Id::new("nodo_status"))
                .anchor(egui::Align2::LEFT_BOTTOM, egui::vec2(16.0, -58.0))
                .show(ctx, |ui| { ui.label(&self.status); });
        }
    }
}
