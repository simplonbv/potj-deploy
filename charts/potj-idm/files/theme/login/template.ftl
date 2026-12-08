<#--
  Page layout for every login page: the kik-os sign-in card
  (kik-os components/login-panel/card.html — the patterns modal panel, small,
  with the Kik-OS logo on top, the body and the footer bar), the same markup
  the Django app's sign-in and password-reset pages render. Neutral, like
  those: Kik-OS's own stylesheets and the card's, no installation theme.

  A page fills these sections:
    form     the card's body (fields, text); inside the one <form>
    buttons  the footer bar's buttons
    after    after the card's form (passkey forms, which may not nest)
    header   the page's title (when showPageTitle)
    info     a line under the body (when displayInfo)

  A page that gives a formId gets the card as one <form id="modal-panel-body">
  posting to the login action (or formAction, where the page posts elsewhere:
  the consent page posts to url.oauthAction); formId is Keycloak's own id for the form, kept
  as a data attribute, and formGuard turns on the double-submit guard (the
  button named "login" is disabled on submit). Without a formId the card is a
  <div>: for pages that only tell something (error.ftl, info.ftl) and for the
  pages inherited from Keycloak's base theme (consent, logout, OTP, ...).
  Those bring their own form, and forms may not nest; on some of them,
  such as consent, Keycloak has no login action and reading url.loginAction
  fails the page.
-->
<#macro kikMessage type summary>
    <#-- kik-os has warning/error/info/notice; a failed sign-in is an error,
         as on the Django page. -->
    <#local kikType ={"success": "info"}[type]!type>
    <p class="pat-message ${kikType}" role="alert">${kcSanitize(summary)?no_esc}</p>
</#macro>
<#macro registrationLayout bodyClass="" displayInfo=false displayMessage=true displayRequiredFields=false showPageTitle=true formGuard=false formId="" formAction="">
<#local cardTag = formId?has_content?then("form", "div")>
<#local assets = properties.kikAssetsUrl!"/assets">
<!DOCTYPE html>
<html lang="${lang}"<#if realm.internationalizationEnabled> dir="${(locale.rtl)?then('rtl','ltr')}"</#if>>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>${msg("loginTitle", (realm.displayName!realm.name))}</title>
    <link rel="stylesheet" href="${assets}/kik-os/kik-os.built.css">
    <link rel="stylesheet" href="${assets}/kik-os/kik-os-components.built.css">
    <link rel="stylesheet" href="${assets}/libraries/kik-os/components/login-panel/login-panel.css">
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
<body class="${bodyClass}" dir="<#if realm.internationalizationEnabled && (locale.rtl)!false>rtl<#else>ltr</#if>" data-page-id="login-${pageId}">
<div id="pat-modal-panel-space" class="modal-space">
    <dialog class="small kik-login pat-modal-panel" id="pat-modal-panel" open>
        <div class="modal-panel-contents pat-scroll-box pat-injection-sentinel" id="modal-panel-contents">
<${cardTag}
    id="modal-panel-body"
    class="modal-panel-body pat-form"<#if formId?has_content>
    method="post"
    action="<#if formAction?has_content>${formAction}<#else>${url.loginAction}</#if>"
    data-kc-form="${formId}"<#if formGuard>
    onsubmit="if (this.login) this.login.disabled = true; return true;"</#if></#if>>
    <div class="splash-header"><#include "kik-os-logo.ftl"></div>

    <div class="container">
        <#if realm.internationalizationEnabled && locale.supported?size gt 1>
            <p id="kc-locale" class="kik-login-locales">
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
            <p id="kc-username" class="kik-login-username">
                <strong id="kc-attempted-username">${auth.attemptedUsername}</strong>
                <a id="reset-login" href="${url.loginRestartFlowUrl}">${msg("restartLoginTooltip")}</a>
            </p>
        </#if>

        <#-- App-initiated actions should not see warnings about the need to
             complete the action during login. -->
        <#if displayMessage && message?has_content && (message.type != 'warning' || !isAppInitiatedAction??)>
            <@kikMessage type=message.type summary=message.summary />
        </#if>

        <#nested "form">

        <#if auth?has_content && auth.showTryAnotherWayLink()>
            <p><a href="#" id="try-another-way"
                  onclick="document.forms['kc-select-try-another-way-form'].requestSubmit();return false;">${msg("doTryAnotherWay")}</a></p>
        </#if>

        <#if switchOrganizationEnabled?? && switchOrganizationEnabled>
            <p><a href="#" id="switch-organization"
                  onclick="document.forms['kc-switch-organization-form'].requestSubmit();return false;">${msg("doSwitchOrganization")}</a></p>
        </#if>

        <#nested "socialProviders">

        <#if displayInfo>
            <div id="kc-info" class="kik-login-info">
                <#nested "info">
            </div>
        </#if>
    </div>

    <div class="modal-panel-footer modal-panel-main-button-bar pat-button-bar pat-bumper">
        <#nested "buttons">
    </div>
</${cardTag}>
        <#-- Forms of their own, which may not sit inside the card's form. -->
        <#if auth?has_content && auth.showTryAnotherWayLink()>
            <form id="kc-select-try-another-way-form" action="${url.loginAction}" method="post" hidden>
                <input type="hidden" name="tryAnotherWay" value="on"/>
            </form>
        </#if>
        <#if switchOrganizationEnabled?? && switchOrganizationEnabled>
            <form id="kc-switch-organization-form" action="${url.loginAction}" method="post" hidden>
                <input type="hidden" name="switchOrganization" value="true"/>
            </form>
        </#if>
        <#nested "after">
        </div>
    </dialog>
</div>
</body>
</html>
</#macro>

<#-- Identity provider buttons (municipality IdPs), shared by login.ftl and
     login-username.ftl. -->
<#macro socialProviders>
    <#if realm.password && social?? && social.providers?has_content>
        <div id="kc-social-providers" class="kik-login-providers">
            <p>${msg("identity-provider-login-label")}</p>
            <p>
                <#list social.providers as p>
                    <a data-once-link id="social-${p.alias}" class="pat-button" href="${p.loginUrl}">${p.displayName!}</a>
                </#list>
            </p>
        </div>
    </#if>
</#macro>

<#-- Fields as the patterns partials render them (pat-form-field-text /
     -password): a label with the input inside. -->
<#macro textField label name value="" type="text" autocomplete="" autofocus=false invalid=false id="">
<label class="">
    ${label}
    <input tabindex="0" type="${type}" id="${(id?has_content)?then(id, name)}" name="${name}" value="${value}"<#if autocomplete?has_content> autocomplete="${autocomplete}"</#if><#if autofocus> autofocus</#if> required<#if invalid> aria-invalid="true"</#if> dir="ltr">
</label>
</#macro>
<#macro fieldError field>
    <#if messagesPerField.existsError(field)>
        <p class="pat-message warning" role="alert">${kcSanitize(messagesPerField.get(field))?no_esc}</p>
    </#if>
</#macro>
