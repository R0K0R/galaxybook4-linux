# Galaxy Book4 on Linux: speakers, webcam, fingerprint reader

On Linux, the Galaxy Book4's speakers sound thin and its webcam looks poor. The
hardware is fine: Windows ships tuning data and processing that Linux does not
have. This repository documents what that is, where it lives, and how to run it
on Linux, **using the files from your own laptop**. It also has two fixes for the
fingerprint reader, which need no Samsung files.

Status: all three work on one machine, a **Galaxy Book4 Pro 360** (NT960QGK, audio
subsystem `144D:C892`, Meteor Lake), on Linux 7.3 with SOF firmware 2.14.1.
Other models are untested. Reports are welcome.

| | What Linux lacked | Details |
|---|---|---|
| Speakers | Maxim's speaker processing (DSM) on Intel's audio DSP, with Samsung's 254 parameters | [docs/speakers.md](docs/speakers.md) |
| Webcam | the IPU6's image processor, with the tuning for this camera module | [docs/webcam.md](docs/webcam.md) |
| Fingerprint reader | crashes, and valid fingers being rejected | [docs/fingerprint.md](docs/fingerprint.md) |

## No Samsung files here

The library, the parameters and the camera tuning belong to Samsung, Maxim and
their suppliers. They are not in this repository; please do not open issues or
pull requests that contain them. `extract.sh` takes them from the Windows
installation or the recovery partition you already have:

```sh
sudo ./extract.sh                          # Samsung's recovery partition, by its label
./extract.sh --from /mnt/windows           # a mounted Windows partition
./extract.sh --from /path/to/install.wim   # the factory image itself
```

It only reads the source, and writes `out/speakers`, `out/webcam` and checksums.
It needs `wimlib-imagex` for factory images. If you deleted both Windows and the
recovery partition, there is currently no source this repository can point you to.

Checksums of the files that work here (Galaxy Book4 Pro 360 factory image):

```
0beb44ed98550e8ed531556b0a5610007066d0c3468e7236772effee3de6221e  dsm_mtl_lib.bin
1fff01287c340126b8f0ffdda7b3d5386f54e8e38147b33f5ac634fe8ba5ac62  MaximExtension.inf
fe8e523927ecdc18c8e6d12e7fe54a911ba3dc91a38590d8737255f4b6b54591  OV02C10_KBFC645_MTL.aiqb
```

## Is my model covered?

`MaximExtension.inf` holds speaker parameters for 31 Samsung models, and
`extract.sh` says whether yours is one of them. That means only that parameters
exist. The library here is the Meteor Lake one, and the topology was tested on
one laptop.

## Before you try the speakers

**This drives your speakers through different processing. Wrong settings can
damage them.** Start at low volume, use only the parameters for your own model,
and keep the stock topology to go back to.

## Credits

- Kevin Cuperus: [MAX98390 HDA amplifier driver](https://github.com/thesofproject/linux/pull/5616)
- [Andycodeman/samsung-galaxy-book-linux-fixes](https://github.com/Andycodeman/samsung-galaxy-book-linux-fixes): the 26 MHz sensor driver and the rotation fix the webcam needs
- [TenSeventy7/libfprint-egismoc-sdcp](https://github.com/TenSeventy7/libfprint-egismoc-sdcp): support for the fingerprint reader
- [Sound Open Firmware](https://github.com/thesofproject/sof), and Intel's [ipu6-drivers](https://github.com/intel/ipu6-drivers) and [ipu6-camera-hal](https://github.com/intel/ipu6-camera-hal)

A complete NixOS setup is in [R0K0R/nixos](https://github.com/R0K0R/nixos/tree/main/features/hardware/samsung-galaxybook).

Scripts and text: MIT. `speakers/maxim-dsm-topology.patch` changes SOF files and
is BSD-3-Clause like them;
the patches in `fingerprint/` change libfprint and are LGPL-2.1-or-later like it. Not affiliated with Samsung, Maxim/Analog Devices or Intel.
