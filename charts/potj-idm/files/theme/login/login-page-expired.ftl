<#import "template.ftl" as layout>
<#-- The sign-in page has expired: Keycloak shows it when a sign-in step is
     opened again after the flow moved on (a refresh, the back button, or the
     sign-in carried on in another tab). Laid out like the consent page: no
     logo, the title on the modal toolbar, a pat-message that says what
     happened, and the two ways on in the button bar (Daniel, 2026-12-08). -->
<@layout.registrationLayout showPageTitle=false showSplash=false modalToolbar=true; section>
    <#if section = "header">
        ${msg("pageExpiredTitle")}
    <#elseif section = "form">
        <p class="pat-message info" id="kc-page-expired">${msg("kikPageExpiredExplanation")}</p>
    <#elseif section = "buttons">
        <a tabindex="0" id="loginContinueLink" class="pat-button default" href="${url.loginAction}">${msg("kikPageExpiredContinue")}</a>
        <a tabindex="0" id="loginRestartLink" class="pat-button" href="${url.loginRestartFlowUrl}">${msg("kikPageExpiredRestart")}</a>
    </#if>
</@layout.registrationLayout>
