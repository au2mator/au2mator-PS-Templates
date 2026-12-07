# au2mator PowerShell Templates for Self-Service Services

PowerShell templates for building your own services for the **au2mator Self-Service Portal**, plus a few helper scripts for the portal itself. Start with the service template, add your form fields and your own code, and save the script in your au2mator PowerShell script path.

## Which file do I use?

| File | Use it for |
|---|---|
| Template v2-0.ps1 | **Recommended service template** (type: *New Service*). Code Template V 2.0 with the au2mator Hook (au2mator 5.0.8 or later), `a2m_` variables, authentication through KeyVault, stored credentials or Azure Automation variables, log levels, and mails in several languages through the Graph API or SMTP. All au2mator service repos use this template. |
| Question v2-0.ps1 | Template for a **PowerShell question** in the same V 2.0 style (hook, KeyVault/Stored/Other authentication, texts in German and English). |
| Template v1-5.ps1 | Previous service template (type: *New Service*). Includes stored credentials, a Teams card, mail with German umlauts, and mail sending through the Graph API. |
| Template v1-6-DEV.ps1 | Development version of the next template with global mail settings. Teams integration is still being tested, so use it only if you want to try it. |
| Template v1-3.ps1, Template v1-4.ps1 | Older template versions (v1.4 added the Teams card). Kept for existing services. |
| Question v1-1.ps1 | Template for a **PowerShell question**, the script that fills a dropdown in a form with live data. |
| Request Approval v1.1.ps1 | Template for an **approval service**. v1.1 fixed variables, added German umlauts for mail, sends mail through the Graph API, and has better mail settings. |
| API Call.ps1 | Example of starting a request in au2mator through the REST API with an API key and a service ID. |
| AppReg.ps1 | Creates the app registration for the au2mator 5.1 **Entra ID** integration (the secret is valid for one year by default). |
| EntraMigration.ps1, Migrate2Entra.ps1 | Helper scripts to migrate au2mator to Entra ID, for example changing user references in the au2mator database from samaccountname to the UPN. **Back up your database first and test in a non-production environment.** |

## How the service template is built

The template is split into regions, so you only touch the parts that are yours:

- **InputParameters:** the form fields of your service as c_* parameters, plus the au2mator parameters InitiatedBy, RequestId, Service, and TargetUserId.
- **Variables:** environment, log path, portal URL, SMTP settings, and Teams settings.
- **CustomVariables and CustomCode:** your own logic.
- **Functions:** logging with Write-au2matorLog and helpers.

## Build a new service in five steps

1. [Install au2mator Self-Service Portal](https://click.au2mator.com/au2matorInstall/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=Readme)
2. [Configure au2mator to run PowerShell scripts](https://click.au2mator.com/StartWithPowerShell/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=Readme)
3. Copy Template v1-5.ps1, rename it, and define your form fields as c_* parameters.
4. Write your logic in the CustomCode region and set the variables for your environment.
5. Save the script in your au2mator PowerShell script path and test the service in the portal.

For dropdowns with live data, use the PowerShell question template, see [click.au2mator.com/QuestionPS](https://click.au2mator.com/QuestionPS/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=Readme).

## Examples

More than 40 finished services built from these templates are in the [au2mator GitHub organization](https://github.com/au2mator), for example [AD-Time-Based-Group-Membership](https://github.com/au2mator/AD-Time-Based-Group-Membership) and [AZURE-Create-Azure-Application-Registration](https://github.com/au2mator/AZURE-Create-Azure-Application-Registration).

## Premier Services

au2mator is happy to support you with automation: [au2mator.com/premier-services](https://au2mator.com/premier-services/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=Readme)

## Contribute

Feel free to add features and find or fix bugs. [www.au2mator.com](https://au2mator.com/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=Readme)