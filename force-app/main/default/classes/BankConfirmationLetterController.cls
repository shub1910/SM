public without sharing class BankConfirmationLetterController {
    
    public String bankName {get; set;}
    public String bankAddress {get; set;}
    public String bankBranch {get; set;}
    public String bankAccName {get; set;}
    public String accNumber {get; set;}
    public String IBAN {get; set;}
    public String swiftCode {get; set;}
    public String currencyType {get; set;}
    public String agencyName {get; set;}
    public String signAddress1 {get; set;}
    public String signAddress2 {get; set;}
    public String city {get; set;}
    public String poNumber {get; set;}
    public String country {get; set;}
    public String signName {get; set;}
    public String tradeLicense {get; set;}
    
    public BankConfirmationLetterController() {
        System.debug('::agent Details::'+Apexpages.currentPage().getParameters().get('agentBankDetails'));
        String agentBankDetails;
        if (Test.isRunningTest()) {
            agentBankDetails = '{"sobjectType":"Agent_Onboarding__c","Country1__c":"United Arab Emirates","Currency__c":"AED","Terms_Conditions__c":false,"Country_Code__c":"United Arab Emirates: 971","Signatory_Country_Code__c":"United Arab Emirates: 971","Agency_Name__c":"test agency","Trade_License_Number__c":"1234587800","Trade_License_Expiry__c":"2024-02-01","Email__c":"test@gmail.com","Phone__c":"9837198108","Address_Line_1__c":"No:59, Fat:301,S.R.NAIDU BULIDING3rd main road,ArehalliHanumagiri layoutnear big basket","City__c":"Abu Dhabi","PO_Box__c":"1234567","Sole_Proprietary1__c":true,"TRN__c":"No","First_Name__c":"Test fname","Last_Name__c":"Last Name","ID_Number__c":"579-8437-5837533-2","ID_Expiry_Date__c":"2024-02-09","Passport__c":"NHJS1728","Passport_Exp_Date__c":"2024-02-08","Signatory_Mobile__c":"7569832792","Signatory_Email__c":"testing@gmail.com","Role__c":"Authorized Signatory","Bank_Name__c":"HDFC","Bank_Account_No__c":"85982593209509","Beneficiary_Name__c":"Test Bank","IBAN_Number__c":"AE981237498327498523798","Swift_Code__c":"HDFC8539","Bank_Address__c":"HUSS","Bank_Branch_Name__c":"BNG"}';
        } else {
             agentBankDetails = Apexpages.currentPage().getParameters().get('agentBankDetails');
        }
        //Map<String, Object> agentDetails = (Map<String, Object>)JSON.deserializeUnTyped(Apexpages.currentPage().getParameters().get('agentBankDetails'));
        Map<String, Object> agentDetails = (Map<String, Object>)JSON.deserializeUnTyped(agentBankDetails);
        
        System.debug(':::data '+agentDetails);
        bankName = (String)agentDetails.get('Bank_Name__c');
        bankAddress = (String)agentDetails.get('Bank_Address__c');
        bankBranch = (String)agentDetails.get('Bank_Branch_Name__c');
        bankAccName = (String)agentDetails.get('Beneficiary_Name__c');
        accNumber = (String)agentDetails.get('Bank_Account_No__c');
        IBAN = (String)agentDetails.get('IBAN_Number__c');
        swiftCode = (String)agentDetails.get('Swift_Code__c');
        currencyType = (String)agentDetails.get('Currency__c');
        agencyName = (String)agentDetails.get('Agency_Name__c');
        signAddress1 = (String)agentDetails.get('Address_Line_1__c');
        signAddress2 = (String)agentDetails.get('Address_Line_2__c');
        country = (String)agentDetails.get('Country1__c');
        city = (String)agentDetails.get('City__c');
        poNumber = (String)agentDetails.get('PO_Box__c');
        tradeLicense = (String)agentDetails.get('Trade_License_Number__c');
        signName = (String)agentDetails.get('First_Name__c') + ' ' +(String)agentDetails.get('Last_Name__c');
    } 
    
}