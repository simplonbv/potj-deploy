<#import "template.ftl" as layout>
<@layout.registrationLayout displayMessage=false; section>
    <#if section = "header">
        <#if messageHeader??>
            ${kcSanitize(msg("${messageHeader}"))?no_esc}
        <#else>
            ${message.summary}
        </#if>
    <#elseif section = "form">
        <div id="kc-info-message">
            <p class="pat-message info">${message.summary}<#if requiredActions??><#list requiredActions>: <b><#items as reqActionItem>${kcSanitize(msg("requiredAction.${reqActionItem}"))?no_esc}<#sep>, </#items></b></#list></#if></p>
            <#if !skipLink??>
                <#if pageRedirectUri?has_content>
                    <div class="button-bar"><a class="pat-button default" href="${pageRedirectUri}">${msg("backToApplication")}</a></div>
                <#elseif actionUri?has_content>
                    <div class="button-bar"><a class="pat-button default" href="${actionUri}">${msg("proceedWithAction")}</a></div>
                <#elseif (client.baseUrl)?has_content>
                    <div class="button-bar"><a class="pat-button default" href="${client.baseUrl}">${msg("backToApplication")}</a></div>
                </#if>
            </#if>
        </div>
    </#if>
</@layout.registrationLayout>
