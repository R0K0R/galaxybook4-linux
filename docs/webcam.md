# Webcam

## Why it looks poor

The webcam is not a USB camera but a bare OmniVision OV02C10 sensor that delivers
undeveloped raw data.

- **Windows** develops it in the image processor of Intel's IPU6, with a tuning
  file made for this camera module.
- **Linux with libcamera** develops it in software. The usual tuning file for this
  sensor has black level, white balance and exposure, and little else.

## The files

Driver package `ov02c10.inf_amd64_*`:

| File | |
|---|---|
| `OV02C10_KBFC645_MTL.aiqb` | the tuning; `KBFC645` is the camera module |
| `graph_settings_OV02C10_KBFC645_MTL.xml` | the processing pipeline's settings |

The `.aiqb` is data, not a driver. Intel's Linux camera stack uses the same format:
its own files for this sensor, for three other modules, name the same library
version (LibIQ 2.0.359.0).

## What you need

1. A working sensor driver. This laptop clocks the sensor at 26 MHz, which the
   mainline driver rejects up to and including 7.4: see
   [samsung-galaxy-book-linux-fixes](https://github.com/Andycodeman/samsung-galaxy-book-linux-fixes).
2. `intel-ipu6-psys`, the image processor's driver, from
   [ipu6-drivers](https://github.com/intel/ipu6-drivers). Install only that module:
   the package's own `ov02c10` could replace the one from step 1.
3. `ipu6-camera-bins`, `ipu6-camera-hal` (Meteor Lake: `ipu6epmtl`) and `icamerasrc`.
4. The tuning in the HAL's configuration:

   ```sh
   sudo ./webcam/apply.sh /etc/camera/ipu6epmtl out/webcam 4
   ```

5. A virtual webcam for applications: `v4l2loopback` and `v4l2-relayd`.

Test with

```sh
gst-launch-1.0 icamerasrc ! video/x-raw,format=NV12,width=1920,height=1080 ! videoconvert ! autovideosink
```

## Notes

- **Linux 7.4:** `v4l2_subdev_pad_ops.set_fmt` takes one more argument
  (`const struct v4l2_subdev_client_info *`). Out-of-tree sensor drivers need it;
  `intel-ipu6-psys` builds unchanged. Compile-tested only so far.
- **48 extra cameras:** the IPU6's raw outputs appear as devices named `ipu6` that
  never give a picture. In WirePlumber, disable devices with `device.product.name = "ipu6"`.
- **CPU:** the HAL delivers NV12. Converting that to YUY2 for the virtual webcam
  costs about 22 % of a core at 1080p30.

The complete setup as one NixOS module:
[webcam-intel.nix](https://github.com/R0K0R/nixos/blob/main/features/hardware/samsung-galaxybook/webcam-intel.nix).
