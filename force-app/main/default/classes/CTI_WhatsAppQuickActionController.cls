/**
* @Name : CTI_WhatsAppQuickActionController
* @Description : This controller class handles WhatsApp messaging quick actions from Salesforce UI. 
*                It manages phone number retrieval, message preview generation, and outbound 
*                WhatsApp message sending with template support.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 23, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 23, 2026 | Prajwal Tijare | Initial Version
* 1.1 | Mar 23, 2026 | Prajwal Tijare | Added DateTime field handling with date/time split and time adjustment
**/
public with sharing class CTI_WhatsAppQuickActionController {
    
    public static final String WHATSAPP_PERMISSION = 'Enable_WhatsApp';
    
    public class PhoneNumberWrapper {
        @AuraEnabled public String fullPhoneNumber { get; set; } 
        @AuraEnabled public String maskedNumber { get; set; } 
        @AuraEnabled public String displayLabel { get; set; }
        @AuraEnabled public String fieldName { get; set; }
        @AuraEnabled public String countryCode { get; set; }
    }
    
    public class MessageResult {
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String message { get; set; }
        @AuraEnabled public String executionId { get; set; }
        
        public MessageResult() {
            this.success = false;
            this.message = '';
            this.executionId = '';
        }
    }
    
    public class PreviewResult {
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String previewMessage { get; set; }
        @AuraEnabled public List<String> parameterValues { get; set; }
        @AuraEnabled public String templateBody { get; set; }
        @AuraEnabled public String message { get; set; }
        
        public PreviewResult() {
            this.success = false;
            this.parameterValues = new List<String>();
        }
    }
    
    public class TemplateWrapper {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String value { get; set; }
        
        public TemplateWrapper(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
    
    private class FieldInfo {
        public String fieldName;
        public String fieldType;
        public String value;
        public Integer originalPosition;
        
        public FieldInfo(String fieldName, String fieldType, String value, Integer originalPosition) {
            this.fieldName = fieldName;
            this.fieldType = fieldType;
            this.value = value;
            this.originalPosition = originalPosition;
        }
    }
    
    @AuraEnabled
    public static Boolean checkUserPermission() {
        try {
            Boolean hasPermission = FeatureManagement.checkPermission(WHATSAPP_PERMISSION);
            system.debug('hasPermission '+hasPermission);
            return hasPermission;            
        } catch (Exception e) {
            throw new AuraHandledException('Error checking permissions: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static List<PhoneNumberWrapper> getPhoneNumbers(Id recordId) {
        try {
            String objectType = recordId.getSObjectType().getDescribe().getName();
            List<PhoneNumberWrapper> results = new List<PhoneNumberWrapper>();
            
            if(objectType == 'Customer_Unit__c'){
                Customer_Unit__c cu = [Select Id, Account__c From Customer_Unit__c Where Id =:recordId LIMIT 1];
                if(cu != null && cu.Account__c != null){
                    recordId = cu.Account__c;
                    objectType = 'Account';
                }
            }
            if (objectType == 'Lead') {
                
                Lead lead = [SELECT Id, MobilePhone, Mobile_Country_Code__c,Alternate_Mobile_Number__c,Alternate_Mobile_Number_2__c, 
                             Alternate_Mobile_Number_3__c,Alternate_Mobile_Country_Code__c
                             FROM Lead 
                             WHERE Id = :recordId LIMIT 1];
                
                if (String.isNotBlank(lead.MobilePhone)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(lead.Mobile_Country_Code__c) ? 
                        lead.Mobile_Country_Code__c : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + lead.MobilePhone;
                    wrapper.maskedNumber = maskPhoneNumber(lead.MobilePhone);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'MobilePhone';
                    wrapper.displayLabel = 'Primary Number : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
                if (String.isNotBlank(lead.Alternate_Mobile_Number__c)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(lead.Alternate_Mobile_Country_Code__c) ? 
                        lead.Alternate_Mobile_Country_Code__c : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + lead.Alternate_Mobile_Number__c;
                    wrapper.maskedNumber = maskPhoneNumber(lead.Alternate_Mobile_Number__c);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Alternate_Mobile_Number__c';
                    wrapper.displayLabel = 'Alternate Number 1 : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
                if (String.isNotBlank(lead.Alternate_Mobile_Number_2__c)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(lead.Alternate_Mobile_Country_Code__c) ? 
                        lead.Alternate_Mobile_Country_Code__c : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + lead.Alternate_Mobile_Number_2__c;
                    wrapper.maskedNumber = maskPhoneNumber(lead.Alternate_Mobile_Number_2__c);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Alternate_Mobile_Number_2__c';
                    wrapper.displayLabel = 'Alternate Number 2 : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
                if (String.isNotBlank(lead.Alternate_Mobile_Number_3__c)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(lead.Alternate_Mobile_Country_Code__c) ? 
                        lead.Alternate_Mobile_Country_Code__c : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + lead.Alternate_Mobile_Number_3__c;
                    wrapper.maskedNumber = maskPhoneNumber(lead.Alternate_Mobile_Number_3__c);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Alternate_Mobile_Number_3__c';
                    wrapper.displayLabel = 'Alternate Number 3 : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
            }else if(objectType == 'Calling_List__c'){
                
                String query = 'SELECT Id, Mobile_Number__c, Mobile_Country_Code__c, ' +
                    'Alternate_Mobile_Number__c, Alternate_Mobile_Country_Code__c, ' +
                    'Other_Mobile_Number__c, Other_Mobile_Country_Code__c ' +
                    'FROM ' + objectType + ' WHERE Id = :recordId LIMIT 1';
                
                System.debug('Dynamic Query: ' + query);
                
                SObject record = Database.query(query);
                
                String primaryNumber = (String)record.get('Mobile_Number__c');
                String primaryCountryCode = (String)record.get('Mobile_Country_Code__c');
                
                if (String.isNotBlank(primaryNumber)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(primaryCountryCode) ? primaryCountryCode : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + primaryNumber;
                    wrapper.maskedNumber = maskPhoneNumber(primaryNumber);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Mobile_Number__c';
                    wrapper.displayLabel = 'Primary Number : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
                String alternateNumber = (String)record.get('Alternate_Mobile_Number__c');
                String alternateCountryCode = (String)record.get('Alternate_Mobile_Country_Code__c');
                
                if (String.isNotBlank(alternateNumber)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(alternateCountryCode) ? alternateCountryCode : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + alternateNumber;
                    wrapper.maskedNumber = maskPhoneNumber(alternateNumber);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Alternate_Mobile_Number__c';
                    wrapper.displayLabel = 'Alternate Number : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
                String otherNumber = (String)record.get('Other_Mobile_Number__c');
                String otherCountryCode = (String)record.get('Other_Mobile_Country_Code__c');
                
                if (String.isNotBlank(otherNumber)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(otherCountryCode) ? otherCountryCode : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + otherNumber;
                    wrapper.maskedNumber = maskPhoneNumber(otherNumber);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Other_Mobile_Number__c';
                    wrapper.displayLabel = 'Other Number : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
                System.debug('getPhoneNumbers results: ' + results);
                return results;
            
            } else {
                
                String query = 'SELECT Id, Mobile_Number__c, Mobile_Country_Code__c, ' +
                    'Alternate_Mobile_Number__c, Alternate_Mobile_Country_Code__c ' +
                    'FROM ' + objectType + ' WHERE Id = :recordId LIMIT 1';
                
                System.debug('Dynamic Query: ' + query);
                
                SObject record = Database.query(query);
                
                String primaryNumber = (String)record.get('Mobile_Number__c');
                String primaryCountryCode = (String)record.get('Mobile_Country_Code__c');
                
                if (String.isNotBlank(primaryNumber)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(primaryCountryCode) ? primaryCountryCode : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + primaryNumber;
                    wrapper.maskedNumber = maskPhoneNumber(primaryNumber);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Mobile_Number__c';
                    wrapper.displayLabel = 'Primary Number : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
                
                String alternateNumber = (String)record.get('Alternate_Mobile_Number__c');
                String alternateCountryCode = (String)record.get('Alternate_Mobile_Country_Code__c');
                
                if (String.isNotBlank(alternateNumber)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    String countryCode = String.isNotBlank(alternateCountryCode) ? alternateCountryCode : '971';
                    
                    wrapper.fullPhoneNumber = countryCode + alternateNumber;
                    wrapper.maskedNumber = maskPhoneNumber(alternateNumber);
                    wrapper.countryCode = countryCode;
                    wrapper.fieldName = 'Alternate_Mobile_Number__c';
                    wrapper.displayLabel = 'Alternate Number : ' + wrapper.maskedNumber;
                    results.add(wrapper);
                }
            }
            
            System.debug('getPhoneNumbers results: ' + results);
            return results;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching phone numbers: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<TemplateWrapper> getActiveTemplates(Id recordId) {
        try {
            User currentUser = [SELECT Id, Department_Division__c FROM User WHERE Id = :UserInfo.getUserId()];
            String objectType = recordId.getSObjectType().getDescribe().getName();
            
            if (String.isBlank(currentUser.Department_Division__c)) {
                System.debug('No department division assigned to user');
                return new List<TemplateWrapper>();
            }
            
            List<CTI_WhatsApp_Configuration__mdt> ctiConfigs = [SELECT Id, Department_Division__c 
                                                                FROM CTI_WhatsApp_Configuration__mdt 
                                                                WHERE Department_Division__c = :currentUser.Department_Division__c 
                                                                LIMIT 1];
            
            if (ctiConfigs.isEmpty()) {
                System.debug('No WhatsApp configuration found for department: ' + currentUser.Department_Division__c);
                return new List<TemplateWrapper>();
            }
            
            CTI_WhatsApp_Configuration__mdt ctiConfig = ctiConfigs[0];
            
            List<WhatsApp_Template_Configuration__mdt> templates = [SELECT MasterLabel, DeveloperName 
                                                                    FROM WhatsApp_Template_Configuration__mdt 
                                                                    WHERE CTI_WhatsApp_Configuration__c = :ctiConfig.Id
                                                                    AND Is_Active__c = true
                                                                    AND Agent_Initiated__c = true
                                                                    AND Object_Name__c = :objectType
                                                                    ORDER BY MasterLabel];
            
            List<TemplateWrapper> results = new List<TemplateWrapper>();
            for (WhatsApp_Template_Configuration__mdt template : templates) {
                results.add(new TemplateWrapper(template.MasterLabel, template.DeveloperName));
            }
            return results;
            
        } catch (Exception e) {
            System.debug('Error fetching templates: ' + e.getMessage());
            return new List<TemplateWrapper>();
        }
    }
    
    @AuraEnabled
    public static PreviewResult getMessagePreview(Id recordId, String phoneNumber, String templateName) {
        PreviewResult preview = new PreviewResult();
        
        try {
            String objectType = recordId.getSObjectType().getDescribe().getName();
            User currentUser = [SELECT Id, Email, Department_Division__c FROM User WHERE Id = :UserInfo.getUserId()];
            
            WhatsApp_Template_Configuration__mdt template = [SELECT Number_of_Parameters__c, Parameter_API_Names__c,
                                                             Template_With_Parameters__c, Object_Name__c, 
                                                             MasterLabel, Template_Body__c
                                                             FROM WhatsApp_Template_Configuration__mdt 
                                                             WHERE DeveloperName = :templateName
                                                             AND Object_Name__c = :objectType
                                                             AND Is_Active__c = true
                                                             LIMIT 1];
            
            ProcessFieldsResult processedFields = processFieldsWithDateTime(recordId, template.Parameter_API_Names__c);
            system.debug('processedFields '+processedFields);
            preview.parameterValues = processedFields.parameterValues;
            preview.templateBody = template.Template_Body__c;
            
            String previewMessage = template.Template_Body__c;
            for (Integer i = 0; i < processedFields.parameterValues.size(); i++) {
                String placeholder = '{' + (i + 1) + '}';
                String value = processedFields.parameterValues[i];
                if (String.isBlank(value)) {
                    value = '[Not Available]';
                }
                previewMessage = previewMessage.replace(placeholder, value);
            }
            
            preview.success = true;
            preview.previewMessage = previewMessage;
            
        } catch (Exception e) {
            preview.success = false;
            preview.message = 'Error generating preview: ' + e.getMessage();
        }
        
        return preview;
    }
    
    @AuraEnabled
    public static MessageResult sendWhatsAppMessage(Id recordId, String phoneNumber, String templateName) {
        MessageResult result = new MessageResult();
        
        try {
            String objectType = recordId.getSObjectType().getDescribe().getName();
            Id accountId;
            
            if (objectType == 'Calling_List__c') {
                Calling_List__c callingList = [SELECT Id, Account__c FROM Calling_List__c WHERE Id = :recordId LIMIT 1];
                accountId = callingList.Account__c;
            }
            if(objectType == 'Account'){
                accountId = recordId;
            }
            if(objectType == 'Customer_Unit__c'){
                Customer_Unit__c cu = [Select Id, Account__c From Customer_Unit__c Where Id =:recordId LIMIT 1];
                if(cu != null && cu.Account__c != null){
                    accountId = cu.Account__c;
                }
            }
            
            User currentUser = [SELECT Id, Email, Department_Division__c FROM User WHERE Id = :UserInfo.getUserId()];
            
            CTI_WhatsApp_Configuration__mdt config = [SELECT Department_Division__c, CTI_Flow_Id__c, From_Address__c 
                                                      FROM CTI_WhatsApp_Configuration__mdt 
                                                      WHERE Department_Division__c = :currentUser.Department_Division__c 
                                                      LIMIT 1];
            
            WhatsApp_Template_Configuration__mdt template = [SELECT Number_of_Parameters__c, Parameter_API_Names__c,
                                                             Template_With_Parameters__c, Object_Name__c, 
                                                             MasterLabel, Template_Body__c
                                                             FROM WhatsApp_Template_Configuration__mdt 
                                                             WHERE DeveloperName = :templateName
                                                             AND Object_Name__c = :objectType
                                                             AND Is_Active__c = true
                                                             LIMIT 1];
            
            ProcessFieldsResult processedFields = processFieldsWithDateTime(recordId, template.Parameter_API_Names__c);
            
            String customerName = !processedFields.parameterValues.isEmpty() ? processedFields.parameterValues[0] : '';
            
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
            
            String toAddress = phoneNumber.replace('+', '').replaceAll('[^0-9]', '');
            
            CTI_WhatsAppServiceHandler.FlowExecutionInput flowInput = new CTI_WhatsAppServiceHandler.FlowExecutionInput();
            flowInput.flowId = config.CTI_Flow_Id__c;
            flowInput.fromAddress = config.From_Address__c;
            flowInput.toAddress = toAddress;
            flowInput.recordId = recordId;
            flowInput.customerName = customerName;
            flowInput.templateName = template.MasterLabel;
            flowInput.parameterKeys = parameterKeys;
            flowInput.isAgentInitiated = 'true';
            flowInput.agentEmail = currentUser.Email;
            flowInput.division = currentUser.Department_Division__c;
            flowInput.parameterValues = processedFields.parameterValues;
            
            CTI_WhatsAppServiceHandler.FlowExecutionResponse flowResponse = CTI_WhatsAppServiceHandler.executeWhatsAppFlow(flowInput);
            
            result.success = flowResponse.success;
            result.message = flowResponse.message;
            result.executionId = flowResponse.executionId;
            
            if (flowResponse.success) {
                try {
                    CTI_WhatsAppServiceHandler.WhatsAppDataInput dataInput = new CTI_WhatsAppServiceHandler.WhatsAppDataInput();
                    dataInput.recordId = recordId;
                    dataInput.accountId = accountId;
                    dataInput.toAddress = phoneNumber;
                    dataInput.fromAddress = config.From_Address__c;
                    dataInput.division = config.Department_Division__c;
                    dataInput.templateName = template.MasterLabel;
                    dataInput.actualMessageBody = previewMessage;
                    dataInput.flowId = flowResponse.executionId;
                    dataInput.parameterKeys = parameterKeys;
                    dataInput.parameterValues = processedFields.parameterValues;
                    
                    CTI_WhatsAppServiceHandler.InsertResult insertResult = CTI_WhatsAppServiceHandler.createWhatsAppRecords(dataInput);
                    
                    if (!insertResult.success) {
                        System.debug('Background record creation failed: ' + insertResult.errorMessage);
                    }
                } catch (Exception e) {
                    System.debug('Background record creation failed: ' + e.getMessage());
                }
            }
            
        } catch (Exception e) {
            result.success = false;
            result.message = 'Error: ' + e.getMessage();
        }
        return result;
    }
    
    private static ProcessFieldsResult processFieldsWithDateTime(Id recordId, String parameterApiNames) {
        ProcessFieldsResult result = new ProcessFieldsResult();
        List<FieldInfo> fieldInfos = new List<FieldInfo>();
        
        if (String.isBlank(parameterApiNames)) {
            result.parameterValues = new List<String>();
            return result;
        }
        
        List<String> paramFieldList = parameterApiNames.split(',');
        
        Map<String, String> fieldTypeMap = getFieldTypes(recordId.getSObjectType(), paramFieldList);
        
        Set<String> fieldNames = new Set<String>();
        for (String fieldName : paramFieldList) {
            if (String.isNotBlank(fieldName)) {
                fieldNames.add(fieldName.trim());
            }
        }
        
        List<DynamicRecordFetcher.FieldData> fieldValues = DynamicRecordFetcher.getFieldValues(recordId, fieldNames);
        Map<String, String> fieldValueMap = new Map<String, String>();
        for (DynamicRecordFetcher.FieldData field : fieldValues) {
            fieldValueMap.put(field.fieldName, field.fieldValue);
        }
        
        Integer position = 1;
        for (String fieldName : paramFieldList) {
            String trimmedField = fieldName.trim();
            String fieldType = fieldTypeMap.get(trimmedField);
            String fieldValue = fieldValueMap.containsKey(trimmedField) ? fieldValueMap.get(trimmedField) : '';
            
            FieldInfo fieldInfo = new FieldInfo(trimmedField, fieldType, fieldValue, position);
            fieldInfos.add(fieldInfo);
            position++;
        }
        result.parameterValues = new List<String>();
        for (FieldInfo fieldInfo : fieldInfos) {
            if (fieldInfo.fieldType == 'DATETIME') {
                try {
                    DateTime originalDateTime = DateTime.valueOf(fieldInfo.value);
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
                result.parameterValues.add(fieldInfo.value);
            }
        }
        return result;
    }
    private static Map<String, String> getFieldTypes(SObjectType objectType, List<String> fieldNames) {
        Map<String, String> fieldTypeMap = new Map<String, String>();
        
        try {
            DescribeSObjectResult objDescribe = objectType.getDescribe();
            for (String fieldName : fieldNames) {
                if (String.isNotBlank(fieldName)) {
                    String trimmedField = fieldName.trim();
                    try {
                        DescribeFieldResult fieldDescribe = objDescribe.fields.getMap().get(trimmedField).getDescribe();
                        fieldTypeMap.put(trimmedField, String.valueOf(fieldDescribe.getType()));
                    } catch (Exception e) {
                        fieldTypeMap.put(trimmedField, 'String');
                    }
                }
            }
        } catch (Exception e) {
            System.debug('Error getting field types: ' + e.getMessage());
        }
        
        return fieldTypeMap;
    }
    
    private class ProcessFieldsResult {
        public List<String> parameterValues;
        
        public ProcessFieldsResult() {
            this.parameterValues = new List<String>();
        }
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
    
    private static String maskPhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber) || phoneNumber.length() < 4) {
            return phoneNumber;
        }
        
        Integer visibleDigits = 4;
        String numberStr = phoneNumber;
        
        if (numberStr.length() <= visibleDigits) {
            return numberStr;
        }
        
        String lastFour = numberStr.substring(numberStr.length() - visibleDigits);
        String masked = '*'.repeat(numberStr.length() - visibleDigits) + lastFour;
        return formatMaskedNumber(masked);
    }
    
    private static String formatMaskedNumber(String masked) {
        if (String.isBlank(masked) || masked.length() < 4) {
            return masked;
        }
        String formatted = '';
        for (Integer i = 0; i < masked.length(); i++) {
            if (i > 0 && Math.mod(i, 3) == 0) {
                formatted += ' ';
            }
            formatted += masked.substring(i, i+1);
        }
        
        return formatted;
    }
}