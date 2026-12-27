# Fingerprint reader

Nothing of ours here, only what works on a Galaxy Book4 Pro 360 with the Egis
`1c7a:05a1` reader (check yours with `lsusb`).

The reader only talks over an encrypted session (SDCP), which stock libfprint does
not support for it: fingers enrol, but are forgotten at once.
[TenSeventy7/libfprint-egismoc-sdcp](https://github.com/TenSeventy7/libfprint-egismoc-sdcp)
adds that. It has not merged anything since July 2025, so add these pull requests:

| Pull request | Fixes |
|---|---|
| [#23](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/pull/23) by bobamend | fprintd crashing after a cancelled scan (`assertion failed: (self->task_ssm == NULL)`), and valid fingers being rejected (`SDCP AuthorizedIdentity verification failed`) |
| [#20](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/pull/20) by itAlex240 | a crash with 1 in 256 new keys |

[itAlex240/libfprint-egismoc-sdcp](https://github.com/itAlex240/libfprint-egismoc-sdcp)
bundles both with other fixes and has a package for Arch
([announcement](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/issues/24)).

[#17](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/pull/17) by hilkoc fixes
the same bugs and more, but makes new keys on every use. One owner of this reader
[reports](https://github.com/TenSeventy7/libfprint-egismoc-sdcp/pull/17) losing the
enrolled fingers whenever the keys change, so test that one before relying on it.
