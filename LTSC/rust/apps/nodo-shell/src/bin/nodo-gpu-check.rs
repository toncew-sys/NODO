use eframe::wgpu;

fn main() {
    let instance = wgpu::Instance::new(wgpu::InstanceDescriptor::default());
    let adapters = pollster::block_on(instance.enumerate_adapters(wgpu::Backends::all()));

    println!("NODO GPU DIAGNOSTIC");
    println!("wgpu adapters found: {}", adapters.len());

    for (index, adapter) in adapters.iter().enumerate() {
        let info = adapter.get_info();
        println!(
            "[{index}] name={:?} backend={:?} type={:?} driver={:?} driver_info={:?}",
            info.name, info.backend, info.device_type, info.driver, info.driver_info
        );
    }

    for force_fallback in [false, true] {
        let options = wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::LowPower,
            compatible_surface: None,
            force_fallback_adapter: force_fallback,
        };

        match pollster::block_on(instance.request_adapter(&options)) {
            Ok(adapter) => {
                let info = adapter.get_info();
                println!(
                    "request(force_fallback={force_fallback}): OK name={:?} backend={:?} type={:?}",
                    info.name, info.backend, info.device_type
                );
                println!("  limits: {:?}", adapter.limits());
            }
            Err(error) => println!(
                "request(force_fallback={force_fallback}): NO ADAPTER ({error})"
            ),
        }
    }
}
