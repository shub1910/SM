/**
* @Name : CTI_DataService
* @Description : This service helper class processes CTI requests to generate and email Account Statements (SOA) and Receipt PDFs.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 9, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 9, 2026 | Prajwal Tijare  | Initial Version
**/
global Without sharing class CTI_DataService {
    
    public static CTI_ResponseWrapper fetchSOAData(String unitId, String accountId) {
        try {
            String result = SendSOAHandlerFromCallingList.generateAndEmailPDF(unitId);
            
            if (result.contains('Email sent successfully')) {
                return new CTI_ResponseWrapper(200, result);
            } else {
                return new CTI_ResponseWrapper(400, 'Failed to send SOA');
            }
            
        } catch (Exception e) {
            return new CTI_ResponseWrapper(500, 'Error generating SOA: ' + e.getMessage());
        }
    }
    
    public static CTI_ResponseWrapper fetchReceiptsData(String unitId, String accountId) {
        try {
            
            Receipt__c recentReceipt = getMostRecentReceipt(unitId);
            if (recentReceipt == null) {
                return new CTI_ResponseWrapper(404, 'No receipts found');
            }
            
            Map<Id, Id> receiptToContentVerId = ReceiptEmailHelper.generateAndLinkDocuments(new List<Receipt__c>{recentReceipt});
            
            if (receiptToContentVerId.isEmpty() || !receiptToContentVerId.containsKey(recentReceipt.Id)) {
                return new CTI_ResponseWrapper(500, 'Failed to generate receipt PDF');
            }
            
            ReceiptEmailHelper.sendEmails(new List<Receipt__c>{recentReceipt}, receiptToContentVerId);
            
            return new CTI_ResponseWrapper(200, 'Receipt processed and emailed successfully');
            
        } catch (Exception e) {
            return new CTI_ResponseWrapper(500, 'Error processing receipt: ' + e.getMessage());
        }
    }
    
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static Receipt__c getMostRecentReceipt(String unitId) {
        Set<String> oracleStatuses = Constants.RECEIPT_ORACLE_STATUS;
        Set<String> approvalStatuses = Constants.RECEIPT_APPROVAL_STATUS;
        
        String query = 'SELECT Id, Name, Sales_Booking__c, Customer_Unit__c, ' +
            'Customer_Unit__r.Sales_Booking__c ' +
            'FROM Receipt__c ';
        
        List<String> conditions = new List<String>();
        conditions.add('Customer_Unit__c = :unitId');
        conditions.add('Oracle_Receipt_Status__c IN :oracleStatuses');
        conditions.add('Approval_Status__c IN :approvalStatuses');
        
        query += 'WHERE ' + String.join(conditions, ' AND ') + ' ';
        query += 'ORDER BY CreatedDate DESC LIMIT 1';
        
        List<Receipt__c> receipts = Database.query(query);
        return receipts.isEmpty() ? null : receipts[0];
    }
    
    public static CTI_ResponseWrapper sendCampaignEmail(String callinglistId) {
        try {
            if (String.isBlank(callinglistId)) {
                return new CTI_ResponseWrapper(400, 'Calling list ID cannot be blank');
            }
            
            OrgWideEmailAddress oweaObj = getOrganizationWideEmailAddress('SAMANA No_Reply');
            if (oweaObj == null) {
                return new CTI_ResponseWrapper(500, 'Organization-Wide Email Address not found: Samana No Reply. Please contact system administrator.');
            }
            
            List<Calling_List__c> callingLists = [SELECT Id, Name, Account__r.Email_Address__c, Account__r.Name, 
                                                         Customer_Mobile__c, Account__c, Customer_Unit__r.Name
                                                  FROM Calling_List__c 
                                                  WHERE Id = :callinglistId 
                                                  LIMIT 1];
            
            if (callingLists.isEmpty()) {
                return new CTI_ResponseWrapper(404, 'Calling list record not found');
            }
            
            Calling_List__c callingList = callingLists[0];
            String recipientEmail = callingList.Account__r.Email_Address__c;
            if (String.isBlank(recipientEmail)) {
                return new CTI_ResponseWrapper(400, 'Account email address not found');
            }
            
            EmailTemplate template = getCampaignEmailTemplate('Robo_Campaign_Template');
            if (template == null) {
                return new CTI_ResponseWrapper(500, 'Email template not found: Robo_Campaign_Template');
            }
            
            String subject = template.Subject;
            if (String.isNotBlank(subject)) {
                subject = subject.replace('{!Calling_List__c.Customer_Unit__c}', callingList.Customer_Unit__r.Name);
            }
            String htmlBody = template.HtmlValue;
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[]{recipientEmail});
            mail.setSubject(subject);
            mail.setHtmlBody(htmlBody);
            mail.setSaveAsActivity(true);
            mail.setWhatId(callinglistId);
            
            if (!Test.isRunningTest()) {
                mail.setOrgWideEmailAddressId(oweaObj.Id);
            }
            
            Messaging.SendEmailResult[] results = Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{mail});
            
            if (results != null && results.size() > 0) {
                Messaging.SendEmailResult result = results[0];
                if (result.isSuccess()) {
                    System.debug('Campaign email sent successfully to: ' + recipientEmail + ' from OWEA: ' + oweaObj.DisplayName);
                    return new CTI_ResponseWrapper(200, 'Email sent successfully');
                } else {
                    String errorMsg = '';
                    for (Messaging.SendEmailError error : result.getErrors()) {
                        errorMsg += error.getMessage() + '; ';
                    }
                    return new CTI_ResponseWrapper(400, 'Failed to send email: ' + errorMsg);
                }
            } else {
                return new CTI_ResponseWrapper(500, 'Unknown error occurred while sending email');
            }
            
        } catch (Exception e) {
            System.debug('Exception in sendCampaignEmail: ' + e.getMessage());
            return new CTI_ResponseWrapper(500, 'Error: ' + e.getMessage());
        }
    }
    
    private static EmailTemplate getCampaignEmailTemplate(String templateName) {
        try {
            List<EmailTemplate> templates = [SELECT Id, DeveloperName, Subject, Body, HtmlValue 
                                             FROM EmailTemplate 
                                             WHERE DeveloperName = :templateName 
                                             LIMIT 1];
            return templates.isEmpty() ? null : templates[0];
        } catch (QueryException e) {
            System.debug('Error querying email template: ' + e.getMessage());
            return null;
        }
    }
    
    private static OrgWideEmailAddress getOrganizationWideEmailAddress(String displayName) {
        try {
            List<OrgWideEmailAddress> oweaList = [SELECT Id, DisplayName, Address, IsAllowAllProfiles 
                                                  FROM OrgWideEmailAddress 
                                                  WHERE DisplayName = :displayName 
                                                  AND IsAllowAllProfiles = true
                                                  LIMIT 1];
            
            if (!oweaList.isEmpty()) {
                System.debug('Using Organization-Wide Email Address: ' + oweaList[0].DisplayName + ' (' + oweaList[0].Address + ')');
                return oweaList[0];
            } else {
                System.debug('Organization-Wide Email Address not found or not allowed for all profiles: ' + displayName);
                return null;
            }
        } catch (QueryException e) {
            System.debug('Error querying Organization-Wide Email Address: ' + e.getMessage());
            return null;
        }
    }
    
    public static CTI_ResponseWrapper sendWhatsAppMessage(String objId, String whatsAppTemplateId) {
        try {
            system.debug('objId '+objId +' whatsAppTemplateId '+whatsAppTemplateId);
            
            Id recordId = (Id) objId;
            String objectType = recordId.getSObjectType().getDescribe().getName();
            
            Id accountId;
            String toNumber;
            String countryCode;
            String customerName;
            
            if (objectType == 'Calling_List__c') {
                
                List<Calling_List__c> callingLists = [SELECT Id, Name, Account__c, Account__r.Name, Account__r.Mobile_Number__c,
                                                      Account__r.Mobile_Country_Code__c
                                                      FROM Calling_List__c 
                                                      WHERE Id = :objId 
                                                      LIMIT 1];
                
                if (callingLists.isEmpty()) {
                    return new CTI_ResponseWrapper(404, 'Calling list record not found');
                }
                
                Calling_List__c callingList = callingLists[0];
                
                if (callingList.Account__c == null) {
                    return new CTI_ResponseWrapper(400, 'No account associated with calling list');
                }
                
                accountId    = callingList.Account__c;
                customerName = callingList.Account__r.Name;
                toNumber     = callingList.Account__r.Mobile_Number__c;
                countryCode  = callingList.Account__r.Mobile_Country_Code__c != null
                    ? (callingList.Account__r.Mobile_Country_Code__c).split(':')[1].trim()
                    : '971';
                
            } else if (objectType == 'Lead') {
                
                List<Lead> leadRecords = [SELECT Id, Name, MobilePhone, Mobile_Country_Code__c
                                          FROM Lead
                                          WHERE Id = :objId
                                          LIMIT 1];
                
                if (leadRecords.isEmpty()) {
                    return new CTI_ResponseWrapper(404, 'Lead record not found');
                }
                
                Lead leadRecord = leadRecords[0];
                
                customerName = leadRecord.Name;
                toNumber     = leadRecord.MobilePhone;
                countryCode  = String.isNotBlank(leadRecord.Mobile_Country_Code__c)
                    ? leadRecord.Mobile_Country_Code__c
                    : '971';
                
            } else {
                return new CTI_ResponseWrapper(400, 'Unsupported object type: ' + objectType);
            }
            
            if (String.isBlank(toNumber)) {
                return new CTI_ResponseWrapper(400, 'No mobile number found on record');
            }
            
            List<WhatsApp_Template_Configuration__mdt> templates = [SELECT Id, DeveloperName, MasterLabel, Number_of_Parameters__c, 
                                                                    Parameter_API_Names__c, Template_With_Parameters__c, CTI_WhatsApp_Configuration__c, 
                                                                    Object_Name__c, Template_Body__c
                                                                    FROM WhatsApp_Template_Configuration__mdt 
                                                                    WHERE DeveloperName = :whatsAppTemplateId 
                                                                    AND Object_Name__c = :objectType
                                                                    AND Is_Active__c = true
                                                                    LIMIT 1];
            system.debug('templates '+templates);
            
            if (templates.isEmpty()) {
                return new CTI_ResponseWrapper(404, 'WhatsApp template not found or inactive: ' + whatsAppTemplateId);
            }
            
            WhatsApp_Template_Configuration__mdt template = templates[0];
            
            List<CTI_WhatsApp_Configuration__mdt> configs = [SELECT Id, Department_Division__c, CTI_Flow_Id__c, From_Address__c 
                                                             FROM CTI_WhatsApp_Configuration__mdt 
                                                             WHERE Id =: template.CTI_WhatsApp_Configuration__c
                                                             LIMIT 1];
            
            if (configs.isEmpty()) {
                return new CTI_ResponseWrapper(404, 'WhatsApp configuration not found for template: ' + whatsAppTemplateId);
            }
            
            CTI_WhatsApp_Configuration__mdt config = configs[0];
            
            String toAddress = countryCode + toNumber.replaceAll('[^0-9]', '');
            
            ProcessFieldsResult processedFields = processFields(objId, template.Parameter_API_Names__c);
            system.debug('processedFields '+processedFields);
            
            if (!processedFields.parameterValues.isEmpty() && String.isNotBlank(processedFields.parameterValues[0])) {
                customerName = processedFields.parameterValues[0];
            }
            
            String previewMessage = template.Template_Body__c;
            for (Integer i = 0; i < processedFields.parameterValues.size(); i++) {
                String placeholder = '{' + (i + 1) + '}';
                String value = processedFields.parameterValues[i];
                if (String.isBlank(value)) {
                    value = '[Not Available]';
                }
                previewMessage = previewMessage.replace(placeholder, value);
            }
            
            String parameterKeys = generateParameterKeys(processedFields.parameterValues.size());
            system.debug('parameterKeys '+parameterKeys);
            
            CTI_WhatsAppServiceHandler.FlowExecutionInput flowInput = new CTI_WhatsAppServiceHandler.FlowExecutionInput();
            flowInput.flowId = config.CTI_Flow_Id__c;
            flowInput.fromAddress = config.From_Address__c;
            flowInput.toAddress = toAddress;
            flowInput.recordId = objId;
            flowInput.customerName = customerName;
            flowInput.templateName = template.MasterLabel;
            flowInput.parameterKeys = parameterKeys;
            flowInput.isAgentInitiated = 'false';
            flowInput.agentEmail = '';
            flowInput.division = config.Department_Division__c;
            flowInput.parameterValues = processedFields.parameterValues;
            system.debug('flowInput '+flowInput);
            
            CTI_WhatsAppServiceHandler.FlowExecutionResponse flowResponse = CTI_WhatsAppServiceHandler.executeWhatsAppFlow(flowInput);
            
            if (flowResponse.success) {
                return new CTI_ResponseWrapper(200, 'WhatsApp message sent successfully');
            } else {
                return new CTI_ResponseWrapper(400, 'Failed to send WhatsApp message: ' + flowResponse.message);
            }
            
        } catch (Exception e) {
            return new CTI_ResponseWrapper(500, 'Error sending WhatsApp message: ' + e.getMessage());
        }
    }
    
    private static ProcessFieldsResult processFields(Id recordId, String parameterApiNames) {
        ProcessFieldsResult result = new ProcessFieldsResult();
        system.debug('recordId '+recordId);
        system.debug('parameterApiNames '+parameterApiNames);
        if (String.isBlank(parameterApiNames)) {
            result.parameterValues = new List<String>();
            return result;
        }
        
        List<String> paramFieldList = parameterApiNames.split(',');
        Set<String> fieldNames = new Set<String>();
        system.debug('paramFieldList '+paramFieldList);
        for (String fieldName : paramFieldList) {
            system.debug('fieldName '+fieldName);
            if (String.isNotBlank(fieldName)) {
                fieldNames.add(fieldName.trim());
            }
        }
        
        // Get field types
        Map<String, String> fieldTypeMap = getFieldTypes(recordId.getSObjectType(), new List<String>(fieldNames));
        system.debug('fieldTypeMap '+fieldTypeMap);
        // Get field values dynamically
        List<DynamicRecordFetcher.FieldData> fieldValues = DynamicRecordFetcher.getFieldValues(recordId, fieldNames);
        Map<String, String> fieldValueMap = new Map<String, String>();
        
        for (DynamicRecordFetcher.FieldData field : fieldValues) {
            fieldValueMap.put(field.fieldName, field.fieldValue);
        }
        
        result.parameterValues = new List<String>();
        
        for (String fieldName : paramFieldList) {
            String trimmedField = fieldName.trim();
            String fieldType = fieldTypeMap.get(trimmedField);
            String fieldValue = fieldValueMap.containsKey(trimmedField) ? fieldValueMap.get(trimmedField) : '';
            
            if (fieldType == 'DATETIME') {
                try {
                    DateTime originalDateTime = DateTime.valueOf(fieldValue);
                    DateTime adjustedDateTime = originalDateTime.addHours(4);
                    String dateValue = adjustedDateTime.format('dd-MM-yyyy');
                    String timeValue = adjustedDateTime.format('h:mm a');
                    
                    result.parameterValues.add(dateValue);
                    result.parameterValues.add(timeValue);
                } catch (Exception e) {
                    result.parameterValues.add('[Not Available]');
                    result.parameterValues.add('[Not Available]');
                }
            } else {
                result.parameterValues.add(fieldValue);
            }
        }
        system.debug('result '+result);
        return result;
    }
    
    private static Map<String, String> getFieldTypes(SObjectType objectType, List<String> fieldNames) {
        Map<String, String> fieldTypeMap = new Map<String, String>();
        
        try {
            DescribeSObjectResult objDescribe = objectType.getDescribe();
            for (String fieldName : fieldNames) {
                if (String.isNotBlank(fieldName)) {
                    try {
                        DescribeFieldResult fieldDescribe = objDescribe.fields.getMap().get(fieldName).getDescribe();
                        fieldTypeMap.put(fieldName, String.valueOf(fieldDescribe.getType()));
                    } catch (Exception e) {
                        fieldTypeMap.put(fieldName, 'STRING');
                    }
                }
            }
        } catch (Exception e) {
            System.debug('Error getting field types: ' + e.getMessage());
        }
        
        return fieldTypeMap;
    }
    
    private static String generateParameterKeys(Integer count) {
        if (count == null || count <= 0) {
            return '';
        }
        
        List<String> keys = new List<String>();
        for (Integer i = 1; i <= count; i++) {
            keys.add(String.valueOf(i));
        }
        
        return String.join(keys, ',');
    }
    
    private class ProcessFieldsResult {
        public List<String> parameterValues;
        
        public ProcessFieldsResult() {
            this.parameterValues = new List<String>();
        }
    }
    
    global class CTI_ResponseWrapper {
        public Integer status_code;
        public String status_message;
        
        public CTI_ResponseWrapper(Integer status_code, String status_message) {
            this.status_code = status_code;
            this.status_message = status_message;
        }
    }
}