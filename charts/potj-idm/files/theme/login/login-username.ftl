<#import "template.ftl" as layout>
<#import "passkeys.ftl" as passkeys>
<#-- First step of the identity-first flow (organizations): the e-mail address
     decides which municipality IdP, if any, handles the sign-in. The kik-os
     sign-in card (login-panel.html) without the password field and the
     forgotten-password line. Keycloak's hooks stay: the ids, the double-submit
     guard, the field error state, remember-me (off in the potj realm) and the
     passkey data (after the card's form: forms may not nest). Under the logo
     the installation's byline, as on kik-os's sign-in page (showByline). -->
<@layout.registrationLayout showPageTitle=false showByline=true displayInfo=(realm.password && realm.registrationAllowed && !registrationDisabled??) formGuard=true formId="kc-form-login"; section>
    <#if section = "form">
        <#if realm.password && !usernameHidden??>
            <fieldset class="vertical">
                <@layout.textField label=msg("kikEmail") name="username" value=(login.username!'') autocomplete=(enableWebAuthnConditionalUI?has_content)?then('username webauthn', 'username') autofocus=true invalid=messagesPerField.existsError('username') />
            </fieldset>
            <#if realm.rememberMe>
                <fieldset class="pat-checklist">
                    <label><input id="rememberMe" name="rememberMe" type="checkbox"<#if login.rememberMe??> checked</#if>> ${msg("rememberMe")}</label>
                </fieldset>
            </#if>
        </#if>
    <#elseif section = "buttons">
        <#if realm.password>
            <button tabindex="0" type="submit" class="pat-button default" name="login" id="kc-login">${msg("kikLogIn")}</button>
        </#if>
    <#elseif section = "after">
        <@passkeys.conditionalUIData />
    <#elseif section = "socialProviders">
        <@layout.socialProviders />
    <#elseif section = "info">
        <p>${msg("noAccount")} <a href="${url.registrationUrl}">${msg("doRegister")}</a></p>
    </#if>
</@layout.registrationLayout>
