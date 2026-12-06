![Project Maintenance][maintenance-shield]
[![GitHub Activity][commits-shield]][commits]
[![GitHub Last Commit][last-commit-shield]][commits]

![GitHub Stars][stars-shield]
![GitHub Watchers][watchers-shield]
![GitHub Forks][forks-shield]

[![Community Forum][forum-shield]][forum]

# Arcane for Home Assistant

A [Home Assistant](https://home-assistant.io) app repository for [Arcane](https://getarcane.app) — providing the Arcane Agent app and the Arcane Manager app.

The Arcane Agent app connects a Home Assistant host to a remote Arcane Manager instance, so the manager can manage the Docker engine of the host. It does not provide Arcane itself — you need a running Arcane Manager.

The Arcane Manager app runs the Arcane Manager itself — the web interface, REST API and agent tunnel on port 3552. It can also manage the Docker engine of the Home Assistant host.

[![Add App to Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https://github.com/SirUli/home-assistant-app-arcane)

Please enter the subfolder [arcane-agent](arcane-agent/) or [arcane-manager](arcane-manager/) for further details on the CHANGELOG, README and DOCS of each app.

[commits-shield]: https://img.shields.io/github/commit-activity/y/SirUli/home-assistant-app-arcane.svg
[commits]: https://github.com/SirUli/home-assistant-app-arcane/commits/main
[forum-shield]: https://img.shields.io/badge/community-forum-brightgreen.svg
[forum]: https://community.home-assistant.io/?u=SirUli
[maintenance-shield]: https://img.shields.io/maintenance/yes/2026.svg
[last-commit-shield]: https://img.shields.io/github/last-commit/SirUli/home-assistant-app-arcane.svg
[stars-shield]: https://img.shields.io/github/stars/SirUli/home-assistant-app-arcane.svg?style=social&label=Stars
[forks-shield]: https://img.shields.io/github/forks/SirUli/home-assistant-app-arcane.svg?style=social&label=Forks
[watchers-shield]: https://img.shields.io/github/watchers/SirUli/home-assistant-app-arcane.svg?style=social&label=Watchers
