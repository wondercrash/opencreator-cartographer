# Cartographer bed mesh for OpenCreator

Use a Cartographer V4 with OpenCreator on the Creator 5, for fast bed meshes.

1. [Mount the Cartographer](MOUNT.md)
2. [Install the plugin](INSTALL.md)

> [!NOTE]
> By default, the stock probe taps around the edges to fill the entire mesh, because the Cartographer can't read there. You can [disable this in the config](#settings) if you want.

## Use

- Bed meshes will now use the Cartographer by default.
- Run `CARTOGRAPHER_SCAN_CALIBRATE` and `SAVE_CONFIG` again after moving the Cartographer or the stock probe, or updating the Cartographer's firmware.

## Axis twist compensation

The carriage can tilt slightly as it moves, which makes the Cartographer read a bit too high or low in some parts of the bed. This measures those errors with the stock probe and corrects them in every scan.

It's optional, and the difference is usually small. It's worth trying if your first layer is uneven in the same places every time, even with a new bed mesh.

1. Put the build plate on, heat the bed to the temperature you use most often, and let it heatsoak.
2. Run `CARTOGRAPHER_AXIS_TWIST_COMPENSATION`. It docks any tool, homes, then measures 25 points with the Cartographer and again with the stock probe.
3. Run `SAVE_CONFIG`, then make a new bed mesh.

To undo it, or before removing the plugin, delete the `[axis_twist_compensation cartographer]` section from the end of `printer.cfg` and restart Klipper.

## Settings

`plugins/cartographer.cfg` lists every setting and what it does. Updates replace that file, so put your changes in `cartographer-override.cfg` next to `printer.cfg`, then restart Klipper.

For example, to turn off the edge taps:

```ini
[cartographer_edges]
taps: False
```

The mesh still covers the entire bed, but its edges are estimated from the scan.

## Problems

- **Lost readings or USB errors after a scan:** a few are harmless. If it keeps happening, check that the probe's plug is fully in and the cable doesn't pull on it.
- **A mesh stops with an error about a tap:** check that the build plate is on straight.
- **The probe isn't connected:** Klipper still starts, prints carry on, and it reconnects by itself once the probe is back. Until then, bed meshes use the stock probe, which is slower, and don't extend to the bed's edges. If the probe disconnects during a scan, that mesh stops with an error. `oc-plugin logs cartographer serial-link` shows when it was connected.

## Not supported

- **Touch:** the Cartographer sits too high for it, so that it can clear the bed during tool offset calibration. The stock probe is used instead.
- **Coil temperature calibration:** it needs scipy, which the printer doesn't have. Meshes on a 60°C bed matched the stock probe's without it.
- **Accelerometer:** its pins differ between V4 versions. You don't need it, because the printer has its own.

## Update, disable or uninstall

```sh
oc-plugin update cartographer
oc-plugin disable cartographer    # turn it back on with enable
oc-plugin remove cartographer
```

Update with the command above, not the button in Fluidd or Mainsail: the button doesn't update Cartographer's Python package. If the package is out of date, Klipper shows a warning that says how to update it.

## Tests

```sh
busybox sh tests/run.sh                         # serial-link, install and uninstall scripts
python3 tests/loader_test.py                    # klippy/cartographer.py
python3 tests/edges_test.py                     # klippy/cartographer_edges.py, needs numpy
PYTHON=python3.13 sh tests/pip-install.sh       # the install script, downloading from PyPI
```

## License

[GPL-3.0](LICENSE), for the plugin. The mount has its own license, on its model page.
