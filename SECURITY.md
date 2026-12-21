# Security Policy

## Supported versions

Security fixes are made on the `main` branch and included in the next release.

## Scope

Home Remote is an offline app that sends infrared commands to **home appliances**.
It requests no internet access.

Please report, for example:

- another app on the phone being able to make Home Remote send commands or read
  its data
- the app requesting more permissions than it needs, or sending data anywhere
- a bundled code or protocol that can put an appliance into an unsafe state
- a secret or personal data committed to the repository

Not in scope:

- cars, garage doors, alarm systems and locks, which the app does not support
- the fact that infrared has no authentication: anyone in line of sight can send a
  command to an appliance
- vulnerabilities in Android, Flutter or the appliances themselves, which should
  go to their vendors

## Reporting privately

Do not describe a security or safety problem in a public issue.

1. Use GitHub's private vulnerability reporting:
   <https://github.com/Umida0105/home-remote/security/advisories/new>
2. If that page is not available, open an issue at
   <https://github.com/Umida0105/home-remote/issues> that only asks for a private
   contact, with no details.

Include the app version, phone model, Android version and steps to reproduce.
