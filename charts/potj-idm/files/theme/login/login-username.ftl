<#import "template.ftl" as layout>
<#import "passkeys.ftl" as passkeys>
<#-- First step of the identity-first flow (organizations): the e-mail address
     decides which municipality IdP, if any, handles the sign-in.
     The form is the kik-os sign-in form (kik_os/project/templates/
     registration/login.html) without the password field and without the
     "forgot password" line under the button. Keycloak's own hooks stay: the
     ids, the double-submit guard, the field error state, remember-me (off in
     the potj realm) and the passkey data. -->
<@layout.registrationLayout showPageTitle=false displayInfo=(realm.password && realm.registrationAllowed && !registrationDisabled??); section>
    <#if section = "form">
        <#if realm.password>
            <form id="kc-form-login" method="post" action="${url.loginAction}" class="pat-form" onsubmit="login.disabled = true; return true;">
                <#if !usernameHidden??>
                    <fieldset class="vertical">
                        <label>${msg("kikEmail")}
                            <input id="username" type="text" name="username" autocomplete="${(enableWebAuthnConditionalUI?has_content)?then('username webauthn', 'username')}" required autofocus value="${(login.username!'')}" aria-invalid="<#if messagesPerField.existsError('username')>true</#if>" dir="ltr">
                        </label>
                    </fieldset>
                    <#if realm.rememberMe>
                        <fieldset class="pat-checklist">
                            <label><input id="rememberMe" name="rememberMe" type="checkbox"<#if login.rememberMe??> checked</#if>> ${msg("rememberMe")}</label>
                        </fieldset>
                    </#if>
                </#if>
                <div class="button-bar">
                    <button id="kc-login" type="submit" class="pat-button default" name="login">${msg("kikLogIn")}</button>
                </div>
            </form>
        </#if>
        <@passkeys.conditionalUIData />
    <#elseif section = "socialProviders">
        <@layout.socialProviders />
    <#elseif section = "info">
        <p>${msg("noAccount")} <a href="${url.registrationUrl}">${msg("doRegister")}</a></p>
    </#if>
</@layout.registrationLayout>
