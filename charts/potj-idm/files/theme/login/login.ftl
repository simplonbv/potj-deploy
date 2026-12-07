<#import "template.ftl" as layout>
<#import "passkeys.ftl" as passkeys>
<#-- Address and password on one page (a flow without the identity-first
     step): the kik-os sign-in card as it is. -->
<@layout.registrationLayout showPageTitle=false displayInfo=realm.password && realm.registrationAllowed && !registrationDisabled?? formGuard=true formId="kc-form-login"; section>
    <#if section = "form">
        <#if realm.password>
            <fieldset class="vertical">
                <#if !usernameHidden??>
                    <@layout.textField label=msg("kikEmail") name="username" value=(login.username!'') autocomplete=(enableWebAuthnConditionalUI?has_content)?then('username webauthn', 'username') autofocus=true invalid=messagesPerField.existsError('username','password') />
                </#if>
                <@layout.textField label=msg("kikPassword") name="password" type="password" autocomplete="current-password" autofocus=usernameHidden?? invalid=messagesPerField.existsError('username','password') />
                <#if realm.resetPasswordAllowed>
                    <p class="kik-login-forgot"><a href="${url.loginResetCredentialsUrl}">${msg("kikForgotPassword")}</a></p>
                </#if>
            </fieldset>
            <#if realm.rememberMe && !usernameHidden??>
                <fieldset class="pat-checklist">
                    <label><input id="rememberMe" name="rememberMe" type="checkbox"<#if login.rememberMe??> checked</#if>> ${msg("rememberMe")}</label>
                </fieldset>
            </#if>
            <input type="hidden" id="id-hidden-input" name="credentialId" <#if auth.selectedCredential?has_content>value="${auth.selectedCredential}"</#if>>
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
