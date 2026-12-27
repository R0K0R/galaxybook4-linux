# Fingerprint reader

The reader in the Galaxy Book4 Pro 360 is an Egis `1c7a:05a1`. It only talks over
an encrypted session (SDCP), which stock libfprint does not support for it.
[TenSeventy7/libfprint-egismoc-sdcp](https://github.com/TenSeventy7/libfprint-egismoc-sdcp)
adds that. Two bugs remained; `fingerprint/` has our patches for them, against
that project's `4d128d4`.

## Use the upstream pull requests first

Others have since fixed the same bugs there, more thoroughly. None is merged as of
2026-12-28:

- [#17](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/pull/17) by hilkoc and
  [#23](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/pull/23) by bobamend
  finish the interrupted operation properly, which is the actual cause of the crash.
  Our patch only turns the crash into an error.
- [#24](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/issues/24) announces a
  community version that bundles the open fixes.

The patches here are smaller and have been in daily use on one laptop, so they may
still be useful as a reference. Do not combine them with those pull requests: they
change the same places.

## 1. fprintd crashes: `libfprint-egismoc-open-busy.patch`

`egismoc_open()` asserts that no operation is pending. A cancelled scan can leave one
behind, for example when a password is typed instead. The next use then aborts the
whole of fprintd, and fingerprint login fails for sudo, polkit and the lock screen
at once. The patch reports "device busy" instead, which PAM handles.

## 2. Finger accepted, password asked anyway: `libfprint-egismoc-sdcp-identify-retry.patch`

fprintd exits when idle and restores the session keys from disk when it starts again.
If the reader has opened a new session in the meantime, every answer fails its
signature check:

```
SDCP AuthorizedIdentity verification failed.
Device reported an error during verify: Device SDCP Identify response was not valid
```

The patch drops the outdated keys and asks for **one** more scan, which connects
afresh. A second failure is an error as before. A retry authorizes nothing.

## Results on this laptop

| | Before | With both patches |
|---|---|---|
| Crashes | 5108 in the journal, 2026-07-04 to 2026-09-07 | none in 550 starts since 2026-10-08 |
| Outdated session | fell back to the password | 14 times, each answered with a new scan request |
