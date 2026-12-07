@isTest
public class BankConfirmationLetterControllerTest {
	@isTest
    static void testConstructorWithMockData(){
        String agentBankDetails = '{"sobjectType":"Agent_Onboarding__c","Country1__c":"United Arab Emirates","Currency__c":"AED","Terms_Conditions__c":false,"Country_Code__c":"United Arab Emirates: 971","Signatory_Country_Code__c":"United Arab Emirates: 971","Agency_Name__c":"test agency","Trade_License_Number__c":"1234587800","Trade_License_Expiry__c":"2024-02-01","Email__c":"test@gmail.com","Phone__c":"9837198108","Address_Line_1__c":"No:59, Fat:301,S.R.NAIDU BULIDING3rd main road,ArehalliHanumagiri layoutnear big basket","City__c":"Abu Dhabi","PO_Box__c":"1234567","Sole_Proprietary1__c":true,"TRN__c":"No","First_Name__c":"Test fname","Last_Name__c":"Last Name","ID_Number__c":"579-8437-5837533-2","ID_Expiry_Date__c":"2024-02-09","Passport__c":"NHJS1728","Passport_Exp_Date__c":"2024-02-08","Signatory_Mobile__c":"7569832792","Signatory_Email__c":"testing@gmail.com","Role__c":"Authorized Signatory","Bank_Name__c":"HDFC","Bank_Account_No__c":"85982593209509","Beneficiary_Name__c":"Test Bank","IBAN_Number__c":"AE981237498327498523798","Swift_Code__c":"HDFC8539","Bank_Address__c":"HUSS","Bank_Branch_Name__c":"BNG"}';
        
        Test.setCurrentPageReference(new PageReference('/apex/fakePage'));
        ApexPages.currentPage().getParameters().put('agentBankDetails', agentBankDetails);
		
        BankConfirmationLetterController controller = new BankConfirmationLetterController();
        
        System.assertEquals('HDFC', controller.bankName);
        System.assertEquals('HUSS', controller.bankAddress);
        System.assertEquals('BNG', controller.bankBranch);
        System.assertEquals('Test Bank', controller.bankAccName);
        System.assertEquals('85982593209509', controller.accNumber);
        System.assertEquals('AE981237498327498523798', controller.IBAN);
        System.assertEquals('HDFC8539', controller.swiftCode);
        System.assertEquals('AED', controller.currencyType);
        System.assertEquals('test agency', controller.agencyName);
        System.assertEquals('No:59, Fat:301,S.R.NAIDU BULIDING3rd main road,ArehalliHanumagiri layoutnear big basket', controller.signAddress1);
        System.assertEquals('United Arab Emirates', controller.country);
        System.assertEquals('Abu Dhabi', controller.city);
        System.assertEquals('1234567', controller.poNumber);
        System.assertEquals('1234587800', controller.tradeLicense);
        System.assertEquals('Test fname Last Name', controller.signName);
    }
}