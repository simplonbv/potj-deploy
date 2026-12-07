<#import "template.ftl" as layout>
<#-- Second step of the identity-first flow; the layout shows the e-mail
     address entered in the first step above the field. The kik-os sign-in
     card's password field, forgotten-password line and button. -->
<@layout.registrationLayout showPageTitle=false formGuard=true formId="kc-form-login"; section>
    <#if section = "form">
        <fieldset class="vertical">
            <@layout.textField label=msg("kikPassword") name="password" type="password" autocomplete="current-password" autofocus=true invalid=messagesPerField.existsError('password') />
            <#if realm.resetPasswordAllowed>
                <p class="kik-login-forgot"><a href="${url.loginResetCredentialsUrl}">${msg("kikForgotPassword")}</a></p>
            </#if>
        </fieldset>
    <#elseif section = "buttons">
        <button tabindex="0" type="submit" class="pat-button default" name="login" id="kc-login">${msg("kikLogIn")}</button>
    </#if>
</@layout.registrationLayout>
