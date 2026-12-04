<#import "template.ftl" as layout>
<#import "passkeys.ftl" as passkeys>
<#-- Failed sign-ins show as one warning above the form, like the Django page. -->
<@layout.registrationLayout showPageTitle=false displayInfo=realm.password && realm.registrationAllowed && !registrationDisabled??; section>
    <#if section = "form">
        <#if realm.password>
            <form id="kc-form-login" class="pat-form" onsubmit="login.disabled = true; return true;" action="${url.loginAction}" method="post">
                <fieldset class="vertical">
                    <#if !usernameHidden??>
                        <label><#if !realm.loginWithEmailAllowed>${msg("username")}<#elseif !realm.registrationEmailAsUsername>${msg("usernameOrEmail")}<#else>${msg("email")}</#if>
                            <input id="username" name="username" value="${(login.username!'')}" type="text" required autofocus
                                   autocomplete="${(enableWebAuthnConditionalUI?has_content)?then('username webauthn', 'username')}"
                                   aria-invalid="<#if messagesPerField.existsError('username','password')>true</#if>" dir="ltr">
                        </label>
                    </#if>
                    <label>${msg("password")}
                        <input id="password" name="password" type="password" required autocomplete="current-password"
                               <#if usernameHidden??>autofocus</#if>
                               aria-invalid="<#if messagesPerField.existsError('username','password')>true</#if>" dir="ltr">
                    </label>
                </fieldset>
                <#if realm.rememberMe && !usernameHidden??>
                    <fieldset class="pat-checklist">
                        <label><input id="rememberMe" name="rememberMe" type="checkbox"<#if login.rememberMe??> checked</#if>> ${msg("rememberMe")}</label>
                    </fieldset>
                </#if>
                <input type="hidden" id="id-hidden-input" name="credentialId" <#if auth.selectedCredential?has_content>value="${auth.selectedCredential}"</#if>>
                <div class="button-bar">
                    <button type="submit" class="pat-button default" name="login" id="kc-login">${msg("doLogIn")}</button>
                </div>
                <#if realm.resetPasswordAllowed>
                    <p class="kik-sign-in-forgot"><a href="${url.loginResetCredentialsUrl}">${msg("doForgotPassword")}</a></p>
                </#if>
            </form>
        </#if>
        <@passkeys.conditionalUIData />
    <#elseif section = "socialProviders">
        <@layout.socialProviders />
    <#elseif section = "info">
        <p>${msg("noAccount")} <a href="${url.registrationUrl}">${msg("doRegister")}</a></p>
    </#if>
</@layout.registrationLayout>
