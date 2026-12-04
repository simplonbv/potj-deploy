<#import "template.ftl" as layout>
<#import "passkeys.ftl" as passkeys>
<#-- First step of the identity-first flow (organizations): the e-mail address
     decides which municipality IdP, if any, handles the sign-in. -->
<@layout.registrationLayout showPageTitle=false displayInfo=(realm.password && realm.registrationAllowed && !registrationDisabled??); section>
    <#if section = "form">
        <#if realm.password>
            <form id="kc-form-login" class="pat-form" onsubmit="login.disabled = true; return true;" action="${url.loginAction}" method="post">
                <#if !usernameHidden??>
                    <fieldset class="vertical">
                        <label><#if !realm.loginWithEmailAllowed>${msg("username")}<#elseif !realm.registrationEmailAsUsername>${msg("usernameOrEmail")}<#else>${msg("email")}</#if>
                            <input id="username" name="username" value="${(login.username!'')}" type="text" required autofocus
                                   autocomplete="${(enableWebAuthnConditionalUI?has_content)?then('username webauthn', 'username')}"
                                   aria-invalid="<#if messagesPerField.existsError('username')>true</#if>" dir="ltr">
                        </label>
                    </fieldset>
                    <#if realm.rememberMe>
                        <fieldset class="pat-checklist">
                            <label><input id="rememberMe" name="rememberMe" type="checkbox"<#if login.rememberMe??> checked</#if>> ${msg("rememberMe")}</label>
                        </fieldset>
                    </#if>
                </#if>
                <div class="button-bar">
                    <button type="submit" class="pat-button default" name="login" id="kc-login">${msg("doLogIn")}</button>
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
