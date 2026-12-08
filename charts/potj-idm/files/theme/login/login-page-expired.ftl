<#import "template.ftl" as layout>
<#-- The sign-in page has expired (an old tab, the back button): as the
     consent page, no logo and no h2 in the card (Daniel, 2026-12-08) - the
     title on the modal header bar (modalToolbar), the two ways on as patterns
     rich text. Keycloak's own words (pageExpiredMsg1/2, doClickHere); its
     default page set a space before each full stop. -->
<@layout.registrationLayout showPageTitle=false showSplash=false modalToolbar=true; section>
    <#if section = "header">
        ${msg("pageExpiredTitle")}
    <#elseif section = "form">
        <article id="kc-page-expired" class="pat-rich">
            <p id="instruction1">${msg("pageExpiredMsg1")} <a id="loginRestartLink" href="${url.loginRestartFlowUrl}">${msg("doClickHere")}</a>.</p>
            <p id="instruction2">${msg("pageExpiredMsg2")} <a id="loginContinueLink" href="${url.loginAction}">${msg("doClickHere")}</a>.</p>
        </article>
    </#if>
</@layout.registrationLayout>
