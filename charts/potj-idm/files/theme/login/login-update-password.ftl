<#import "template.ftl" as layout>
<#-- Choosing a password: kik-os registration/password_reset_confirm.html, with
     Keycloak's "sign out other devices" and, for an app-initiated action, Cancel. -->
<@layout.registrationLayout showPageTitle=false displayMessage=!messagesPerField.existsError('password','password-confirm') formGuard=true formId="kc-passwd-update-form"; section>
    <#if section = "form">
        <@layout.fieldError field="password" />
        <@layout.fieldError field="password-confirm" />
        <fieldset class="vertical">
            <@layout.textField label=msg("kikNewPassword") name="password-new" type="password" autocomplete="new-password" autofocus=true invalid=messagesPerField.existsError('password','password-confirm') />
            <@layout.textField label=msg("kikNewPasswordAgain") name="password-confirm" type="password" autocomplete="new-password" invalid=messagesPerField.existsError('password-confirm') />
        </fieldset>
        <fieldset class="pat-checklist">
            <label><input type="checkbox" id="logout-sessions" name="logout-sessions" value="on"> ${msg("logoutOtherSessions")}</label>
        </fieldset>
    <#elseif section = "buttons">
        <button tabindex="0" type="submit" class="pat-button default" name="login">${msg("kikSave")}</button>
        <#if isAppInitiatedAction??>
            <button tabindex="0" type="submit" class="pat-button" name="cancel-aia" value="true" formnovalidate>${msg("doCancel")}</button>
        </#if>
    </#if>
</@layout.registrationLayout>
