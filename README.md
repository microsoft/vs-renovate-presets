# vs-renovate-presets

This repo houses renovate presets that are shared across our repos.
It is not intended for consumption outside Microsoft 1st party repos.

## Preset graph

The following graph depicts the presets we have and their relationships.

```mermaid
flowchart TD
    configBestPractices --> configRecommended["config:recommended"]
    devdiv --> configBestPractices["config:best-practices"]
    dotnet_packages_below --> group_dotnet_packages
    microbuild --> devdiv
    vs_components --> devdiv
    vs_main_dependencies --> vs_components
    vs_main_dependencies --> group_dotnet_packages
    vs_main_dependencies --> vs_main_dependencies_automated
    public_package_updates_only
    xunitv2
    servicehub_service --> vs_main_dependencies
    servicehub_service --> dotnet_packages_below
    dotnet_packages_LTS --> dotnet_packages_below
```

Extending a preset in your renovate.json file implicitly extends all the presets it points to in the graph.
So for example, extending the `microbuild` preset means you are also extending `devdiv` and `config:recommended`.

A preset in this repo can be consumed in your own repo's renovate.json file by adding an `extends` string starting with `github>microsoft/vs-renovate-presets:` and ending with the filename of the preset.
The `.json` file extension from the preset is optional.

## Recommended starting point

A good starting point renovate.json file for Visual Studio components built with Microbuild is below:

```json
{
    "$schema": "https://docs.renovatebot.com/renovate-schema.json",
    "extends": [
        "github>microsoft/vs-renovate-presets:microbuild",
        "github>microsoft/vs-renovate-presets:vs_main_dependencies"
    ],
    "packageRules": []
}
```

## VS dependency baseline

`vs_main_dependencies_automated.json` caps each package that ships in Visual Studio at the version VS `main` uses.
Don't edit it by hand.

VS official builds publish the `Microsoft.VisualStudio.Renovate.Baseline` package, versioned with VS, to the public
[vs-impl feed](https://dev.azure.com/azure-public/vside/_artifacts/feed/vs-impl). The package contains this preset file.
The [update workflow](.github/workflows/update_vs_baseline.yml) checks the feed every hour, copies the file from the
latest package with [Update-VSBaseline.ps1](.github/scripts/Update-VSBaseline.ps1), and commits any change straight to `main`.
To change which packages are included, edit the package's allowlist in the VS repo.

The workflow validates the file with `renovate-config-validator` before it pushes, then pushes as a GitHub App so `main`
can still require pull requests from everyone else. One-time setup:

1. Create or reuse a GitHub App owned by the `microsoft` org with **Contents: Read and write** repository permission, and install it on this repo.
2. Set the repository variable `VS_BASELINE_APP_CLIENT_ID` to the app's client ID. Then either:
   - store the app's private key in the `VS_BASELINE_APP_PRIVATE_KEY` secret, or
   - leave the secret unset and configure the app's trust policy so this repo's workflow can get a token with GitHub Actions OIDC, as described in
     [create-github-app-token](https://github.com/actions/create-github-app-token/tree/acaece7d8da19e4b5d04e168913c70a76932682e#create-a-token-using-github-actions-oidc).
3. In the `main` branch ruleset, add the app to the bypass list with **Always allow**.
   The ruleset requires pull requests and the `renovate-config-validator` status check, and a direct push has neither,
   so a bypass that only applies to pull requests isn't enough.

## Contributing

This project welcomes contributions and suggestions.  Most contributions require you to agree to a
Contributor License Agreement (CLA) declaring that you have the right to, and actually do, grant us
the rights to use your contribution. For details, visit https://cla.opensource.microsoft.com.

When you submit a pull request, a CLA bot will automatically determine whether you need to provide
a CLA and decorate the PR appropriately (e.g., status check, comment). Simply follow the instructions
provided by the bot. You will only need to do this once across all repos using our CLA.

This project has adopted the [Microsoft Open Source Code of Conduct](https://opensource.microsoft.com/codeofconduct/).
For more information see the [Code of Conduct FAQ](https://opensource.microsoft.com/codeofconduct/faq/) or
contact [opencode@microsoft.com](mailto:opencode@microsoft.com) with any additional questions or comments.

## Trademarks

This project may contain trademarks or logos for projects, products, or services. Authorized use of Microsoft
trademarks or logos is subject to and must follow
[Microsoft's Trademark & Brand Guidelines](https://www.microsoft.com/legal/intellectualproperty/trademarks/usage/general).
Use of Microsoft trademarks or logos in modified versions of this project must not cause confusion or imply Microsoft sponsorship.
Any use of third-party trademarks or logos are subject to those third-party's policies.
