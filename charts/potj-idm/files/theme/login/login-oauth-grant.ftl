<#import "template.ftl" as layout>
<#-- Consent: an app asks for access to the user's account. No logo and no
     h2 in the card (Daniel, 2026-12-08): the app's name is the title of a
     modal header bar (modalToolbar, pat_toolbar's toolbar-title); the card holds the question and the scopes as patterns rich
     text (pat-rich), Yes and No in the card's button bar. The card is the one
     form, posting to Keycloak's OAuth action; Keycloak reads which button
     was pressed from its name (accept or cancel). -->
<@layout.registrationLayout bodyClass="oauth" showPageTitle=false showSplash=false modalToolbar=true formId="kc-oauth-form" formAction=url.oauthAction; section>
    <#if section = "header">
        <#if client.name?has_content>${msg("oauthGrantTitle", advancedMsg(client.name))}<#else>${msg("oauthGrantTitle", client.clientId)}</#if>
    <#elseif section = "form">
        <input type="hidden" name="code" value="${oauth.code}">
        <article id="kc-oauth" class="pat-rich">
            <#if client.attributes.logoUri??>
                <p><img src="${client.attributes.logoUri}" alt=""></p>
            </#if>
            <p>${msg("oauthGrantRequest")}</p>
            <#if oauth.clientScopesRequested?? && oauth.clientScopesRequested?has_content>
                <ul>
                    <#list oauth.clientScopesRequested as clientScope>
                        <li>${advancedMsg(clientScope.consentScreenText)}<#if clientScope.parameterizedScopeParameter??>: <b>${clientScope.parameterizedScopeParameter}</b></#if></li>
                    </#list>
                </ul>
            </#if>
            <#if client.attributes.policyUri?? || client.attributes.tosUri??>
                <p>
                    <#if client.name?has_content>${msg("oauthGrantInformation", advancedMsg(client.name))}<#else>${msg("oauthGrantInformation", client.clientId)}</#if>
                    <#if client.attributes.tosUri??>${msg("oauthGrantReview")} <a href="${client.attributes.tosUri}" target="_blank">${msg("oauthGrantTos")}</a></#if>
                    <#if client.attributes.policyUri??>${msg("oauthGrantReview")} <a href="${client.attributes.policyUri}" target="_blank">${msg("oauthGrantPolicy")}</a></#if>
                </p>
            </#if>
        </article>
    <#elseif section = "buttons">
        <button tabindex="0" type="submit" class="pat-button default" name="accept" id="kc-login" value="${msg("doYes")}">${msg("doYes")}</button>
        <button tabindex="0" type="submit" class="pat-button" name="cancel" id="kc-cancel" value="${msg("doNo")}">${msg("doNo")}</button>
    </#if>
</@layout.registrationLayout>
