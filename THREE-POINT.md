# Pinedra GPU 1.6.3 with three-point filtering

This experimental MiSTer core replaces bilinear filtering in the fixed-function sampler. The launcher selects a separate RBF for Pilotwings 64. The stock GL driver, packet format, texture cache, mip selection and mip blending stay in place. Nearest sampling is unchanged. This version has no run-time filter switch.

## Hardware and timing

The exact image below ran on two MiSTers. It runs at **125 MHz**. Quartus passed the upstream release constraints, which check the GPU at 100 MHz. A separate analysis of the same placement at the actual 125 MHz clock reported **−1.654 ns worst setup slack**. Timing at 125 MHz is unproven. Use the standard Pinedra GPU if this image is unstable.

Seed 1821 used 41,074 of 41,910 ALMs, 553 of 553 RAM blocks and 104 of 112 DSPs. Under the release constraints the worst setup slack was +0.028 ns and worst hold slack was +0.086 ns. The original sampler simulation checked 117,824 valid results, including 39,380 mip blends.

## Source and build

This branch is based on [catallo/pinedra-gpu 1.6.3](https://github.com/catallo/pinedra-gpu/tree/ee56ed34a86db175f71f98030e6c65b68409541b). The four changes relative to that base are in `fpga/own/Pinedra.qsf`, `fpga/own/files.qip`, `rtl/texture/pw_filter.sv` and `rtl/texture/tex_unit.sv`. The project already selects `PND_CLK125=1` and fitter seed 1821. Use Quartus Prime Lite 17.0.2 build 602 for Cyclone V 5CSEBA6U23I7. From `fpga/own` with Quartus in PATH, the build steps are

```sh
python3 ../mkconfstr.py ../confstr/pinedra.txt cfgstr.mif
python3 mk_yc_sin.py yc_sin.mif
quartus_map --read_settings_files=on --write_settings_files=off Pinedra -c Pinedra
quartus_fit --read_settings_files=off --write_settings_files=off --seed=1821 Pinedra -c Pinedra
quartus_asm --read_settings_files=off --write_settings_files=off Pinedra -c Pinedra
quartus_sta Pinedra -c Pinedra
```

The output is `output_files/Pinedra.rbf`. Builds may differ across hosts. The distributed image has SHA-256 `e19b06eeb9e48cc0cf4efce82cfaf027858c67d7f45006fb125a17af33b04c12`. See [COPYING](COPYING) and [NOTICE.md](NOTICE.md) for licensing. The release contains no game program, ROM or game data.
