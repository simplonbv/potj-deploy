<#import "template.ftl" as layout>
<@layout.registrationLayout displayInfo=true displayMessage=!messagesPerField.existsError('username'); section>
    <#if section = "header">
        ${msg("emailForgotTitle")}
    <#elseif section = "form">
        <form id="kc-reset-password-form" class="pat-form" action="${url.loginAction}" method="post">
            <fieldset class="vertical">
                <label><#if !realm.loginWithEmailAllowed>${msg("username")}<#elseif !realm.registrationEmailAsUsername>${msg("usernameOrEmail")}<#else>${msg("email")}</#if>
                    <input type="text" id="username" name="username" required autofocus autocomplete="username"
                           value="${(auth.attemptedUsername!'')}"
                           aria-invalid="<#if messagesPerField.existsError('username')>true</#if>" dir="ltr">
                    <#if messagesPerField.existsError('username')>
                        <em class="warning message">${kcSanitize(messagesPerField.get('username'))?no_esc}</em>
                    </#if>
                </label>
            </fieldset>
            <div class="button-bar">
                <button type="submit" class="pat-button default">${msg("doSubmit")}</button>
            </div>
            <p class="kik-sign-in-forgot"><a href="${url.loginUrl}">${msg("backToLogin")}</a></p>
        </form>
    <#elseif section = "info">
        <p><#if realm.duplicateEmailsAllowed>${msg("emailInstructionUsername")}<#else>${msg("emailInstruction")}</#if></p>
    </#if>
</@layout.registrationLayout>
