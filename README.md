# AIOS — Artificial Intelligence Operating System

AIOS is a project exploring an operating-system environment designed around artificial-intelligence workloads and interactions.

## Project status

**Mark I bootstrap-foundation stage.** The repository contains the [Mark I architecture decision brief](docs/ARCHITECTURE.md) (Gentoo/OpenRC/KDE Plasma on x86-64), the [Mark I–III roadmap](docs/ROADMAP-MARK-I-II-III.md), and the first bootstrap utility — [Stage 3 signature and checksum verification](docs/BOOTSTRAP.md) in `scripts/verify-stage3.sh`, covered by `tests/test-verify-stage3.sh` and CI. It does not yet contain a bootable operating system, kernel, installer, agent runtime, or production environment, and the verification utility only verifies a locally downloaded archive: it does not download, extract, or install anything.

## Initial scope to investigate

- System architecture and the boundary between the operating system and AI services.
- Process, memory, storage, device, and permission management.
- Model and agent runtime integration through explicit, replaceable interfaces.
- Human control, isolation, auditability, and safe execution of agent actions.
- Hardware support, performance requirements, and accessibility.
- Interoperability with existing operating systems and developer tools.

## Design principles

1. **Human control:** AI capabilities must not silently override user or administrator authority.
2. **Security by design:** isolate workloads, minimize privileges, and make permissions visible.
3. **Modularity:** keep the kernel, system services, model runtimes, and user interfaces separable.
4. **Interoperability:** avoid tying the system to one model provider, model format, or hardware vendor.
5. **Honest capability claims:** distinguish prototypes, planned features, and tested functionality.
6. **Privacy and transparency:** document what data is accessed, stored, transmitted, and retained.

## Relationship to other projects

AIOS is a distinct operating-system project. Shared standards may be adopted where useful, but its architecture and roadmap should be maintained in this repository rather than assumed from other projects.

## Architecture baseline

See [the Mark I architecture decision brief](docs/ARCHITECTURE.md) for the selected Gentoo/OpenRC/Plasma baseline, system layers, AI permission boundaries, reproducible bootstrap requirements, and release gates, and [the generation roadmap](docs/ROADMAP-MARK-I-II-III.md) for the Mark I/II/III boundaries and open questions.

## Next steps

Per the architecture brief's milestones, the next engineering milestone is M1 — a verified base system: a verified Stage 3 archive (the utility above) booting a Gentoo AMD64 OpenRC system in QEMU, with required services started and the package inventory and build notes committed. No bootable image exists yet.

## License

See [LICENSE](LICENSE) for the applicable terms.


## Ecosystem integration

This project is part of a set of independent, interoperable open projects. See the [ecosystem integration contract](https://github.com/usamaizm/AIDB/blob/main/docs/ECOSYSTEM_INTEGRATION.md) for its role, interoperability boundaries, and integration principles.

## Contributor attribution

Follow the [shared contributor attribution protocol](https://github.com/usamaizm/AIDB/blob/main/docs/CONTRIBUTOR_ATTRIBUTION.md). Keep the authenticated GitHub actor separate from a contributor's self-declared identity; never infer authorship from account metadata or commit style.
