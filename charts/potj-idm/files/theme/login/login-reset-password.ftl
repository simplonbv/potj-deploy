<#import "template.ftl" as layout>
<#-- Asking for a link to set a password: kik-os registration/password_reset_form.html. -->
<@layout.registrationLayout showPageTitle=false showSplash=false displayMessage=!messagesPerField.existsError('username') formId="kc-reset-password-form"; section>
    <#if section = "form">
        <#-- Patterns' partials/pat_rich.html (rich/rich.html), as kik-os draws it. -->
        <article class="pat-rich"><p><#if realm.duplicateEmailsAllowed>${msg("emailInstructionUsername")}<#else>${msg("emailInstruction")}</#if></p></article>
        <@layout.fieldError field="username" />
        <fieldset class="vertical">
            <@layout.textField label=msg("kikEmail") name="username" value=(auth.attemptedUsername!'') autocomplete="username" autofocus=true invalid=messagesPerField.existsError('username') />
            <p class="kik-login-forgot"><a href="${url.loginUrl}">${msg("kikLogIn")}</a></p>
        </fieldset>
    <#elseif section = "buttons">
        <button tabindex="0" type="submit" class="pat-button default">${msg("kikSendLink")}</button>
    </#if>
</@layout.registrationLayout>
