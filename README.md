# Bolt 6: removing any Composer package deletes every extension's services and routes files

**Reproduces on:** a stock `bolt/project` 6.0.0 with bolt/core 6.1.10 (PHP 8.5, Composer 2.10).

## Steps

```bash
./reproduce.sh
```

or by hand, in any Bolt 6 project:

```bash
composer require brick/math     # any package that is not a Bolt extension
composer remove brick/math
```

## Expected

The project is unchanged: `config/packages/extension_*.yaml` and `config/routes/extension_*.yaml` stay,
Bolt boots.

## Actual

Every `config/packages/extension_*.yaml` and `config/routes/extension_*.yaml` is deleted (in a stock project:
the files of `bolt/article` and `bolt/redactor`). Bolt can no longer boot:

```
Cannot autowire service "Bolt\Redactor\TwigExtension": argument "$projectDir" of method "__construct()"
is type-hinted "string", you should configure its value explicitly.
```

The same happens on `composer update` whenever the update uninstalls a package — for example when a dependency
drops a sub-dependency (`embed/embed` 4.7 → 4.8 removes `ml/json-ld` and `ml/iri`). Composer still reports success.

## Cause

`composer.json` of `bolt/project` registers `Bolt\ComposerScripts\ProjectEventHandler::prePackageUninstall` for
`pre-package-uninstall`. Composer calls it for **every** package it uninstalls. It runs
`bin/console extensions:configure --remove-services`, which deletes the services and routes files of **all**
registered extensions, not only of the package being uninstalled
(`ExtensionsConfigureCommand::deleteExtensionRoutesAndServices()`).

The `post-update-cmd` script then runs `extensions:configure` to copy the files again, but the container cannot be
built without them any more (e.g. `extension_redactor.yaml` holds the `$projectDir` binding of
`Bolt\Redactor\TwigExtension`), so the command fails — and the composer scripts ignore the exit code.
