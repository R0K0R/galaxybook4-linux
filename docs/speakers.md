# Speakers

## How the sound path works

The laptop has four MAX98390 amplifiers (two woofers, two tweeters) behind an
ALC298 codec. Windows processes speaker audio twice:

1. **On Intel's audio DSP:** Maxim's DSM as a loadable module, `dsm_mtl_lib.bin`,
   with Samsung's parameters for the model.
2. **In the amplifiers:** their built-in DSM, calibrated to each voice coil.

Linux had only the second, with a tuning blob from a Chromebook.

## The DSP module

| | |
|---|---|
| Driver package | `intcoed_oemlibpath.inf_amd64_*` |
| Module | `dsmmtl`, UUID `C75061F3-F2B2-4DCC-8F9F-82ABB4131E66` |
| Type | Intel ADSP loadable library, IADK API 4.5.0, signed |
| Accepts | 16-bit stereo, equal input and output rate; anything else and it refuses to start |
| Pins | two inputs (the second is presumably amplifier feedback; it works unconnected), one output |

SOF 2.14.1 accepts and runs it as an external library, with the stock Intel-signed
firmware. The kernel loads it when a topology names its UUID and the file is at

    /lib/firmware/intel/sof-ipc4-lib/mtl/C75061F3-F2B2-4DCC-8F9F-82ABB4131E66.bin

### Three things that make it fail

- **32-bit input.** The module refuses, and SOF 2.14 then crashes the DSP, because
  it ignores the refusal. The topology converts to 16 bit first.
- **`scheduler_domain "DP"` in the topology.** The module's manifest already says
  DP. Set explicitly, the kernel sends an extended header that SOF 2.14 does not
  strip for this module type: firmware error 104.
- **Suspend.** After the DSP's fast ("IMR") boot, SOF reports the library as
  restored although it is not, and every later start fails with error 104.
  In `llext_manager_restore_from_dram()`, the early return on `n_mod == 0`
  comes before the library table is restored, and libraries of this type have no
  such modules. Workaround: `sof_debug=0x80`, which costs about 115 ms per wake-up.

## The parameters

`MaximExtension.inf` has one section per model, `[IntcAzAudModel_<subsystem>_AddReg]`,
with values under `SSTPPCfg\{UUID}\SPK\EFX`. For `144DC892` there are 254: 127 per
channel (ids `0x0100xxxx` and `0x0200xxxx`). Each holds its own id and one signed
32-bit value, little endian. The module takes exactly one such pair per message,
so `maxim-dsm-params.py` writes one topology control for each.

## Installing

You need the SOF source matching your firmware version, `alsatplg`, and the output
of `extract.sh`. Find your subsystem id with `grep Subsystem /proc/asound/card0/codec*`.

```sh
git clone --depth 1 -b v2.14.1 https://github.com/thesofproject/sof && cd sof
patch -p1 < ../speakers/maxim-dsm-topology.patch
t=$PWD/tools/topology/topology2
python3 ../speakers/maxim-dsm-params.py ../out/speakers/MaximExtension.inf 144DC892 > $t/maxim-dsm-params.conf
bash $t/get_abi.sh "$PWD" ipc4 > abi.conf
cat abi.conf $t/sof-hda-generic.conf > in.conf
ALSA_CONFIG_DIR=$t alsatplg -I $t -p -c in.conf -o sof-hda-generic-2ch-maximdsm.tplg \
  -D 'HDA_CONFIG=mix,NUM_DMICS=2,DMIC0_ENHANCED_CAPTURE=true,EFX_DMIC0_TDFB_PARAMS=line2_generic_pm10deg,EFX_DMIC0_DRC_PARAMS=dmic_default'
sudo install -Dm644 sof-hda-generic-2ch-maximdsm.tplg /lib/firmware/intel/sof-ipc4-tplg/
sudo install -Dm644 ../out/speakers/dsm_mtl_lib.bin \
  /lib/firmware/intel/sof-ipc4-lib/mtl/C75061F3-F2B2-4DCC-8F9F-82ABB4131E66.bin
echo 'options snd_sof tplg_filename=sof-hda-generic-2ch-maximdsm.tplg sof_debug=0x80' | sudo tee /etc/modprobe.d/maxim-dsm.conf
```

Those are the defines of the stock `sof-hda-generic-2ch` topology. The stock file
stays in place: remove the modprobe file and reboot to go back. After a reboot,
`dmesg` should say `Loaded firmware library: DSMLIB, version: 1.0.0.0`.

Expect it to be **quieter**: about 5 dB with the same settings, measured with the
built-in microphone. That is Samsung's tuning.

## The amplifiers

The Linux driver takes its tuning from a Chromebook. Two differences from Windows:

- **Volume (`DSM_VOL_CTRL`, `0x23BA`):** Windows writes `0x98` to all four. The
  driver uses `0xA0` for the woofers and `0x8d` for the tweeters.
- **Coil resistance.** The built-in protection compares each coil with a reference.
  The Chromebook's is 7.09 ohm for the woofers; this laptop's measure 3.4. So the
  protection would practically never act.

Windows recalibrates during normal playback: about every 70 seconds it takes 12
samples, ignores unstable ones and those outside 80 to 120 % of the expected value,
and afterwards accepts only slightly *lower* resistances, since a warm coil always
reads higher. It does this for two channels. On Linux, too, only the woofers report
a value: the tweeter blob leaves that measurement off (bit 0 of `DSMIG_EN`, `0x23E0`).

[speaker-calibration.nix](https://github.com/R0K0R/nixos/blob/main/features/hardware/samsung-galaxybook/speaker-calibration.nix)
does the same with a shell script. It needs the extra sysfs attributes from
[max98390-hda.patch](https://github.com/R0K0R/nixos/blob/main/features/hardware/samsung-galaxybook/max98390-hda.patch).
