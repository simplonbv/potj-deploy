<#--
  Page layout for every login page: the kik-os sign-in card
  (kik_os/project/templates/registration/login.html). The stylesheets are the
  Django app's own, in the order kik-os base.html links them.

  showPageTitle=false leaves out the per-page <h2> (the plain sign-in pages,
  which like the Django page only show the installation name).
-->
<#import "footer.ftl" as loginFooter>
<#macro kikMessage type summary>
    <#-- kik-os has warning/error/info/notice; failed sign-ins are a warning
         on the Django page too. -->
    <#local kikType ={"error": "warning", "success": "info"}[type]!type>
    <p class="pat-message ${kikType}" role="alert">${kcSanitize(summary)?no_esc}</p>
</#macro>
<#macro registrationLayout bodyClass="" displayInfo=false displayMessage=true displayRequiredFields=false showPageTitle=true>
<#local assets = properties.kikAssetsUrl!"/assets">
<!DOCTYPE html>
<html lang="${lang}"<#if realm.internationalizationEnabled> dir="${(locale.rtl)?then('rtl','ltr')}"</#if>>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>${msg("loginTitle", (realm.displayName!realm.name))}</title>
    <link rel="stylesheet" href="${assets}/kik-os/kik-os.built.css">
    <link id="kik-theme" rel="stylesheet" href="${assets}/theme/style/all.css">
    <link rel="stylesheet" href="${assets}/kik-os/kik-os-components.built.css">
    <link rel="stylesheet" href="${assets}/libraries/kik-os/components/sign-in/sign-in.css">
    <#-- The theme's page colour (VNG light grey) behind the white card;
         nothing in kik-os applies --body-bg to the page itself. -->
    <style>html { background-color: var(--body-bg, #f8f9fa); }</style>
    <script type="importmap">
        {
            "imports": {
                "rfc4648": "${url.resourcesCommonPath}/vendor/rfc4648/rfc4648.js"
            }
        }
    </script>
    <#if scripts??>
        <#list scripts as script>
            <script src="${script}" type="text/javascript"></script>
        </#list>
    </#if>
    <script type="module">
        <#outputformat "JavaScript">
        import { startSessionPolling } from ${(url.resourcesPath + "/js/authChecker.js")?c};

        startSessionPolling(
            ${url.ssoLoginInOtherTabsUrl?c}
        );
        </#outputformat>
    </script>
    <script type="module">
        document.addEventListener("click", (event) => {
            const link = event.target.closest("a[data-once-link]");
            if (!link) {
                return;
            }
            if (link.getAttribute("aria-disabled") === "true") {
                event.preventDefault();
                return;
            }
            link.setAttribute("role", "link");
            link.setAttribute("aria-disabled", "true");
        });
    </script>
    <#if authenticationSession??>
        <script type="module">
            <#outputformat "JavaScript">
            import { checkAuthSession } from ${(url.resourcesPath + "/js/authChecker.js")?c};

            checkAuthSession(
                ${authenticationSession.authSessionIdHash?c}
            );
            </#outputformat>
        </script>
    </#if>
</head>
<body class="kik-os kik-sign-in ${bodyClass}" data-page-id="login-${pageId}">
<div id="main" class="kik-sign-in-page">
    <main class="kik-sign-in-card pat-well" role="main">
        <h1>${realm.displayName!realm.name}</h1>

        <#if realm.internationalizationEnabled && locale.supported?size gt 1>
            <p id="kc-locale" class="kik-sign-in-locales">
                <#list locale.supported as l>
                    <#if l.languageTag == locale.currentLanguageTag>
                        <strong>${l.label}</strong>
                    <#else>
                        <a href="${l.url}" lang="${l.languageTag}">${l.label}</a>
                    </#if><#sep> · </#sep>
                </#list>
            </p>
        </#if>

        <#if showPageTitle>
            <h2 id="kc-page-title"><#nested "header"></h2>
        </#if>

        <#if auth?has_content && auth.showUsername() && !auth.showResetCredentials()>
            <#nested "show-username">
            <p id="kc-username" class="kik-sign-in-username">
                <strong id="kc-attempted-username">${auth.attemptedUsername}</strong>
                <a id="reset-login" href="${url.loginRestartFlowUrl}">${msg("restartLoginTooltip")}</a>
            </p>
        </#if>

        <#if displayRequiredFields>
            <p class="kik-sign-in-required"><span class="required">*</span> ${msg("requiredFields")}</p>
        </#if>

        <#-- App-initiated actions should not see warnings about the need to
             complete the action during login. -->
        <#if displayMessage && message?has_content && (message.type != 'warning' || !isAppInitiatedAction??)>
            <@kikMessage type=message.type summary=message.summary />
        </#if>

        <#nested "form">

        <#if auth?has_content && auth.showTryAnotherWayLink()>
            <form id="kc-select-try-another-way-form" action="${url.loginAction}" method="post">
                <input type="hidden" name="tryAnotherWay" value="on"/>
                <p><a href="#" id="try-another-way"
                      onclick="document.forms['kc-select-try-another-way-form'].requestSubmit();return false;">${msg("doTryAnotherWay")}</a></p>
            </form>
        </#if>

        <#if switchOrganizationEnabled?? && switchOrganizationEnabled>
            <form id="kc-switch-organization-form" action="${url.loginAction}" method="post">
                <input type="hidden" name="switchOrganization" value="true"/>
                <p><a href="#" id="switch-organization"
                      onclick="document.forms['kc-switch-organization-form'].requestSubmit();return false;">${msg("doSwitchOrganization")}</a></p>
            </form>
        </#if>

        <#nested "socialProviders">

        <#if displayInfo>
            <div id="kc-info" class="kik-sign-in-info">
                <#nested "info">
            </div>
        </#if>

        <@loginFooter.content/>
    </main>
</div>
</body>
</html>
</#macro>

<#-- Identity provider buttons (municipality IdPs), shared by login.ftl and
     login-username.ftl. -->
<#macro socialProviders>
    <#if realm.password && social?? && social.providers?has_content>
        <div id="kc-social-providers" class="kik-sign-in-providers">
            <p>${msg("identity-provider-login-label")}</p>
            <div class="button-bar">
                <#list social.providers as p>
                    <a data-once-link id="social-${p.alias}" class="pat-button" href="${p.loginUrl}">${p.displayName!}</a>
                </#list>
            </div>
        </div>
    </#if>
</#macro>
