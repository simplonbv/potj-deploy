<#import "template.ftl" as layout>
<#-- A message (link sent, password set, an action to take): kik-os
     registration/password_reset_done.html — the text, one way on. -->
<@layout.registrationLayout displayMessage=false showPageTitle=false formSends=false; section>
    <#if section = "form">
        <div id="kc-info-message">
            <p>${message.summary}<#if requiredActions??><#list requiredActions>: <b><#items as reqActionItem>${kcSanitize(msg("requiredAction.${reqActionItem}"))?no_esc}<#sep>, </#items></b></#list></#if></p>
        </div>
    <#elseif section = "buttons">
        <#if !skipLink??>
            <#if pageRedirectUri?has_content>
                <a class="pat-button default" href="${pageRedirectUri}">${msg("backToApplication")}</a>
            <#elseif actionUri?has_content>
                <a class="pat-button default" href="${actionUri}">${msg("proceedWithAction")}</a>
            <#elseif (client.baseUrl)?has_content>
                <a class="pat-button default" href="${client.baseUrl}">${msg("backToApplication")}</a>
            </#if>
        </#if>
    </#if>
</@layout.registrationLayout>
