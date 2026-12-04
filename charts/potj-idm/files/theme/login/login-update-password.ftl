<#import "template.ftl" as layout>
<@layout.registrationLayout displayMessage=!messagesPerField.existsError('password','password-confirm'); section>
    <#if section = "header">
        ${msg("updatePasswordTitle")}
    <#elseif section = "form">
        <form id="kc-passwd-update-form" class="pat-form" onsubmit="login.disabled = true; return true;" action="${url.loginAction}" method="post">
            <fieldset class="vertical">
                <label>${msg("passwordNew")}
                    <input type="password" id="password-new" name="password-new" required autofocus autocomplete="new-password"
                           aria-invalid="<#if messagesPerField.existsError('password','password-confirm')>true</#if>" dir="ltr">
                    <#if messagesPerField.existsError('password')>
                        <em class="warning message">${kcSanitize(messagesPerField.get('password'))?no_esc}</em>
                    </#if>
                </label>
                <label>${msg("passwordConfirm")}
                    <input type="password" id="password-confirm" name="password-confirm" required autocomplete="new-password"
                           aria-invalid="<#if messagesPerField.existsError('password-confirm')>true</#if>" dir="ltr">
                    <#if messagesPerField.existsError('password-confirm')>
                        <em class="warning message">${kcSanitize(messagesPerField.get('password-confirm'))?no_esc}</em>
                    </#if>
                </label>
            </fieldset>
            <fieldset class="pat-checklist">
                <label><input type="checkbox" id="logout-sessions" name="logout-sessions" value="on"> ${msg("logoutOtherSessions")}</label>
            </fieldset>
            <div class="button-bar">
                <button type="submit" class="pat-button default" name="login">${msg("doSubmit")}</button>
                <#if isAppInitiatedAction??>
                    <button type="submit" class="pat-button" name="cancel-aia" value="true">${msg("doCancel")}</button>
                </#if>
            </div>
        </form>
    </#if>
</@layout.registrationLayout>
