use eframe::egui;

#[derive(Default)]
pub struct CalculatorState {
    pub display: String,
    pub accumulator: f64,
    pub pending: Option<char>,
    pub reset_next: bool,
}

pub fn show(ctx: &egui::Context, open: &mut bool, state: &mut CalculatorState) {
    egui::Window::new("NODO Calculator").open(open).resizable(false).show(ctx, |ui| {
        ui.add(egui::TextEdit::singleline(&mut state.display).desired_width(220.0).interactive(false));
        let keys = [["7", "8", "9", "÷"], ["4", "5", "6", "×"], ["1", "2", "3", "−"], ["C", "0", ".", "+"]];
        for row in keys {
            ui.horizontal(|ui| for key in row {
                if ui.button(key).clicked() { press(key, state); }
            });
        }
        ui.horizontal(|ui| {
            if ui.button("=").clicked() { calculate(state); }
            if ui.button("±").clicked() {
                if let Ok(n) = state.display.parse::<f64>() { state.display = (-n).to_string(); }
            }
        });
    });
}

fn press(key: &str, s: &mut CalculatorState) {
    match key {
        "C" => *s = CalculatorState::default(),
        "+" | "−" | "×" | "÷" => {
            if let Ok(n) = s.display.parse::<f64>() { s.accumulator = n; }
            s.pending = key.chars().next();
            s.reset_next = true;
        }
        "." => { if s.reset_next { s.display = "0".into(); s.reset_next = false; } if !s.display.contains('.') { s.display.push('.'); } }
        digit => { if s.reset_next { s.display.clear(); s.reset_next = false; } s.display.push_str(digit); }
    }
}

fn calculate(s: &mut CalculatorState) {
    let rhs = s.display.parse::<f64>().unwrap_or(0.0);
    let result = match s.pending {
        Some('+') => Some(s.accumulator + rhs),
        Some('−') => Some(s.accumulator - rhs),
        Some('×') => Some(s.accumulator * rhs),
        Some('÷') if rhs != 0.0 => Some(s.accumulator / rhs),
        Some('÷') => None,
        _ => Some(rhs),
    };
    s.display = result.map(|n| n.to_string()).unwrap_or_else(|| "Error: división entre cero".into());
    s.pending = None;
    s.reset_next = true;
}


#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn adds_two_numbers() {
        let mut state = CalculatorState {
            display: "7".into(),
            accumulator: 5.0,
            pending: Some('+'),
            reset_next: false,
        };
        calculate(&mut state);
        assert_eq!(state.display, "12");
    }

    #[test]
    fn division_by_zero_is_reported() {
        let mut state = CalculatorState {
            display: "0".into(),
            accumulator: 9.0,
            pending: Some('÷'),
            reset_next: false,
        };
        calculate(&mut state);
        assert_eq!(state.display, "Error: división entre cero");
    }
}
