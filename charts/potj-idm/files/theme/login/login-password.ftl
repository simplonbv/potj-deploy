<#import "template.ftl" as layout>
<#-- Second step of the identity-first flow; the layout shows the e-mail
     address entered in the first step above the form. -->
<@layout.registrationLayout showPageTitle=false; section>
    <#if section = "form">
        <form id="kc-form-login" class="pat-form" onsubmit="login.disabled = true; return true;" action="${url.loginAction}" method="post">
            <fieldset class="vertical">
                <label>${msg("password")}
                    <input id="password" name="password" type="password" required autofocus autocomplete="current-password"
                           aria-invalid="<#if messagesPerField.existsError('password')>true</#if>" dir="ltr">
                </label>
            </fieldset>
            <div class="button-bar">
                <button type="submit" class="pat-button default" name="login" id="kc-login">${msg("doLogIn")}</button>
            </div>
            <#if realm.resetPasswordAllowed>
                <p class="kik-sign-in-forgot"><a href="${url.loginResetCredentialsUrl}">${msg("doForgotPassword")}</a></p>
            </#if>
        </form>
    </#if>
</@layout.registrationLayout>
