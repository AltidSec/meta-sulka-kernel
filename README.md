# meta-sulka-kernel

This meta-layer provides the kernel hardening metadata used by the default Sulka build, along with the matching runtime `sysctl` settings.

Sulka is a Yocto Linux distribution that focuses on security hardening.
It ships hardened defaults across the kernel, the bootloader and the userspace, and expects the integrator to consciously relax hardening where their product requires it, rather than the other way round.

The hardening is primarily based on the suggestions from [kernel-hardening-checker by a13xp0p0v](https://github.com/a13xp0p0v/kernel-hardening-checker).

## What This Layer Provides

### Kernel Metadata

The kernel configuration lives under `kernel-metadata/sulka-kmeta/features/` as a set of `.scc` features and `.cfg` fragments:

| Feature | Purpose |
|---|---|
| `sulka-security/sulka-cut-attack-surface` | Removes legacy and rarely needed kernel interfaces |
| `sulka-security/sulka-self-protection` | Enables the kernel's own self-protection mechanisms |
| `sulka-security/sulka-no-randstruct` | Disables the structure layout randomization of `sulka-self-protection` |
| `sulka-security/sulka-harden-userspace` | Hardens the kernel/userspace boundary |
| `sulka-security/sulka-security-policy` | Configures the security policy and LSM support |
| `sulka-security/audit` | Enables the kernel audit subsystem |
| `sulka-security/sulka-cut-graphics` | Drops the graphics stack from the kernel |
| `sulka-security/sulka-cut-kernel-modules` | Builds a monolithic kernel with no loadable module support |
| `sulka-security/sulka-kernel-develop` | Relaxes hardening that gets in the way of development and debugging |
| `sulka-security/sulka-debugging` | Lets active ptracers override memory permissions through `/proc/pid/mem`, so debuggers can insert breakpoints, and enables core dumps with a soft size limit of 256 MiB |
| `sulka-read-only-rootfs/sulka-erofs` | Adds the erofs support needed for a read-only root file system |

Several features carry architecture-specific fragments (`-x86_64`, `-arm64`) that are applied alongside the generic ones.

### Recipe Integration

`classes-recipe/sulka-kernel-hardening.bbclass` wires the metadata into the kernel recipe.
It adds `kernel-metadata` to `SRC_URI` as a `kmeta` source and selects the feature sets above through `KERNEL_FEATURES`.
Which features are selected depends on overrides that the Sulka distro sets from its configuration, so hardening, graphics removal, module removal, module signing, read-only rootfs, dm-verity, debuggers and development mode each pull in their own set.
The class also adds the contents of the module signing certificate and the IMA root CA to the kernel task hashes.
New keys at the same path then build the kernel and its modules again, instead of reusing modules signed with the old key from the shared state cache.

`recipes-kernel/linux/linux-yocto_6.18.bbappend` inherits that class for the kernel version Sulka targets.

### Runtime Sysctl Hardening

The layer is not limited to build-time kernel configuration.
`recipes-extended/procps/` appends `sulka-sysctl.conf` to `/etc/sysctl.conf`, covering BPF hardening, `ptrace` scope, kernel pointer restriction, `perf_event` access, oops and warning limits, and protected symlinks and hardlinks.
`/etc/sysctl.conf` belongs to the `procps-sysctl` package, so the settings reach the image only when that package is installed.
The Sulka distro installs it, but with another distro add `procps-sysctl`, or `procps`, which depends on it, to your image.

That bbappend wildcards the patch release of the `procps` version it targets, so it should apply to `wrynose` recipes regardless of the exact used Yocto version.
A version that does not line up fails the build as a dangling bbappend rather than quietly dropping the settings.
The [kas Sulka](https://codeberg.org/AltidSec/kas-sulka) build configuration pins the combination of meta-layers each release is tested against.

## Using This Layer With Another Kernel Recipe

The metadata is written for `linux-yocto` as used by the Sulka build, but it should work with other kernel recipes as long as the kernel versions are reasonably close.

To use it elsewhere, write your own bbappend for your kernel recipe and inherit the class from it:

```
inherit sulka-kernel-hardening
```

In addition, the kernel recipe does need to process kernel metadata, which means inheriting `kernel-yocto` and fetching the [yocto-kernel-cache](https://git.yoctoproject.org/yocto-kernel-cache) as a `kmeta` source.
The `sulka-kernel-hardening` class selects features from the cache, and `kernel-yocto` is required for correct feature parsing.
`linux-yocto` and, for example, `linux-raspberrypi` both fetch the cache. For a recipe that does not, add the class and cache in your bbappend, using the cache branch that matches the kernel version:

```
KMETA = "kernel-meta"
SRC_URI += "git://git.yoctoproject.org/yocto-kernel-cache;type=kmeta;name=meta;branch=yocto-6.18;destsuffix=${KMETA};protocol=https"
SRCREV_meta = "<commit from the yocto-6.18 branch>"
```

Without the cache, the kernel configuration fails with `Feature '...' not found`.

Note that the class keys off the `sulka-hardening` override and the feature overrides that go with it, not off the distro name. Requiring `conf/distro/include/sulka-hardening.inc` from `meta-sulka-distro` sets them, from any distro. Without that include, set the overrides manually as necessary in your own build.

## Layer Information

| | |
|---|---|
| Layer name | `meta-sulka-kernel` |
| Priority | 10 |
| Yocto compatibility | Wrynose (`LAYERSERIES_COMPAT = "wrynose"`) |
| Declared layer dependencies | None |
| Target kernel | `linux-yocto` 6.18 in the default Sulka build |

## Documentation

To get started, read [the quick start guide](https://altidsec.com/sulka/documentation/quick-start.html).
The [user guide](https://altidsec.com/sulka/documentation/user-guide.html) covers the kernel-related topics in depth, including [kernel modules](https://altidsec.com/sulka/documentation/user-guide.html#kernel-modules), [module signing](https://altidsec.com/sulka/documentation/user-guide.html#module-signing), [signing external modules](https://altidsec.com/sulka/documentation/user-guide.html#signing-external-modules) and the full list of [configuration variables](https://altidsec.com/sulka/documentation/user-guide.html#configuration-variables).

If the website is unavailable, the same content can be read from [the documentation repository](https://codeberg.org/AltidSec/sulka-docs/src/branch/main/source).

## Contributing

Send pull requests, patches, comments or questions to the AltidSec repositories in Codeberg, and feel free to open issues to start discussions. Use `*-next` branches as pull request targets.

Maintainer:
Esa Jääskelä <esa.jaaskela@suomi24.fi>

## License

The metadata in this layer is licensed under the MIT license. See [COPYING.MIT](COPYING.MIT) for the full text.
Individual recipes fetch and build upstream components under their own licenses.
