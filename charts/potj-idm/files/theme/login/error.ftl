<#import "template.ftl" as layout>
<#-- Something went wrong: the warning, and the way back to the app. -->
<@layout.registrationLayout displayMessage=false showPageTitle=false formSends=false; section>
    <#if section = "form">
        <div id="kc-error-message">
            <@layout.kikMessage type="warning" summary=message.summary />
            <#if traceId??>
                <p id="traceId">${msg("traceIdSupportMessage", traceId)}</p>
            </#if>
        </div>
    <#elseif section = "buttons">
        <#if !skipLink?? && client?? && client.baseUrl?has_content>
            <a class="pat-button default" id="backToApplication" href="${client.baseUrl}">${msg("backToApplication")}</a>
        </#if>
    </#if>
</@layout.registrationLayout>
