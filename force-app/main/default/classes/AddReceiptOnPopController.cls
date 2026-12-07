/*
 * Name:  AddReceiptOnPopController.apxc
 * Author: Sujata.Moharana@dxfuturetech.com
 * Description: this is a controller class to fetch the all the unidentidied Receipts.
 * Created Date: 20th March 2025
 * Last modified Date: 05 March 2026
 * Last modified By - Vikas Goyal
 * */


public class AddReceiptOnPopController {
    @AuraEnabled(cacheable=true)
    public static Boolean isWithinCCAutoPolicyDate(String recordId) {
        List<Case> cases = [SELECT Existing_Customer_Unit__r.Sales_Booking__r.Deal_Submission_Date__c
                            FROM Case WHERE Id = :recordId LIMIT 1];
        if (cases.isEmpty()) return false;

        Date dealDate = cases[0].Existing_Customer_Unit__r?.Sales_Booking__r?.Deal_Submission_Date__c;
        if (dealDate == null) return false;

        List<AppSetting__mdt> mdt = [SELECT TextValue__c FROM AppSetting__mdt
                                        WHERE DeveloperName = 'CCAutoChargesPolicyDate' LIMIT 1];
        if (mdt.isEmpty() || String.isBlank(mdt[0].TextValue__c)) return false;

        return dealDate < Date.valueOf(mdt[0].TextValue__c);
    }
    @AuraEnabled(cacheable=true)
    public static Case getCaseDetails(String recordId) {
        return [SELECT Id,Existing_Customer_Unit__c,Existing_Customer_Unit__r.Sales_Booking__r.Deal_Submission_Date__c 
                FROM Case WHERE Id = :recordId LIMIT 1];
    }
    @AuraEnabled(cacheable=true)
    public static List<Receipt__c> getUnidentifiedReceipts(String recNumber , String fundTransfer , String btPaymentRef , String recordId) {
        
        String accId;
        if(recordId != null){
            for(Case c : [select id,AccountId from Case where id=:recordId]){
                accId = c.AccountId;
            }
        }
        
        String queryString;

        queryString = 'SELECT Id, Name, Mode_of_Payment__c, Charges_Born_By_Customer__c, Credit_Card_Service_Charge_Amount__c, Service_Charge_Percent__c, Customer_Unit__r.Sales_Booking__r.Deal_Submission_Date__c, Bank_Transaction__r.Name,Bank_Trxn__c, Receipt_Date__c,Unidentified__c,Payment_Reference__c,Transaction_Number__c, Receipt_Amount_Number__c, Receipt_Status__c,Receipt_Number__c,Unapplied_Amount__c FROM Receipt__c WHERE ';

        queryString += ' Receipt_Status__c != \'Cancelled\' ';
        //queryString += ' AND Id NOT IN (Select Receipt__c FROM Case) ';
        queryString += ' AND (Customer_Unit__r.Account__c =: accId OR  Customer_Unit__c = null) '; 
        
        if(recNumber != null && recNumber != '' ){

            recNumber = '%' + recNumber + '%';
            queryString += ' AND ( Name like:recNumber ';
        }
        
        if(fundTransfer != null && fundTransfer != ''){
            fundTransfer = '%' + fundTransfer + '%';
            if(recNumber == null || recNumber == '' )
                queryString += ' AND ( Transaction_Number__c like:fundTransfer ) ';
            else
                queryString += ' OR Transaction_Number__c like:fundTransfer )';
        }else if(recNumber != null && recNumber != ''){
            queryString += ' ) ';
        }

        /*if(btPaymentRef != null && btPaymentRef != ''){
            btPaymentRef = '%' + btPaymentRef + '%';
            if(fundTransfer == null && fundTransfer == '' )
                queryString += ' AND ( Payment_Reference__c like:btPaymentRef ';
            else
                queryString += ' OR Payment_Reference__c like:btPaymentRef ';
        } */ 
        
        /*if(accId != null){
            if((fundTransfer == null || fundTransfer == '') && (recNumber == null || recNumber == '' ))
                queryString += ' AND ( Customer_Unit__r.Account__c =: accId OR Customer_Unit__c = null) )';
            else
                queryString += ' OR Customer_Unit__r.Account__c =: accId OR  Customer_Unit__c = null ) ';
        }
        else if(recNumber != null && recNumber != ''){
            queryString += ' AND  Customer_Unit__c = null ) ';
        }*/
        


        queryString += ' ORDER BY CREATEDDATE DESC limit 200';
        
        System.debug(queryString);

        List<SObject> results = Database.query(queryString);

        return results;

        /*return [SELECT Id, Name, Bank_Transaction__r.Name,Bank_Trxn__c, Receipt_Date__c,Unidentified__c,Payment_Reference__c,Transaction_Number__c, Receipt_Amount_Number__c, Receipt_Status__c,Receipt_Number__c FROM Receipt__c 
                WHERE Customer_Unit__c=null
                AND Receipt_Status__c != 'Cancelled'
                AND Id NOT IN (Select Receipt__c FROM Case) 
                ORDER BY CREATEDDATE DESC];*/
    }
     @AuraEnabled
    public static void storeReceiptOnCase(Id caseId, Id receiptId, String chargesBorn) {
        
        System.debug('Case ID Received: ' + caseId);
        System.debug('Receipt ID Received: ' + receiptId);

        if (caseId == null || receiptId == null) {
            throw new AuraHandledException('Case ID or Receipt ID is missing.');
        }

        try {
            Case caseRecord = new Case(Id = caseId, Receipt__c = receiptId);
            update caseRecord;

            Receipt__c rec = [SELECT Id, Charges_Born_By_Customer__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c,Mode_of_Payment__c FROM Receipt__c WHERE Id = :receiptId LIMIT 1];
            if(rec.Charges_Born_By_Customer__c != 'Yes') {
                rec.Charges_Born_By_Customer__c = chargesBorn;
            }
            if(rec.Mode_of_Payment__c == 'Credit Card') {
                rec.Service_Charge_Percent__c = NewReceiptPageController.getServiceChargePercent();
            }
           //rec.Is_Converted_To_Identified__c = true;
           //rec.Sync_Receipt_to_Oracle__c = true;
            update rec;
        } catch (Exception e) {
            System.debug('ERROR updating Case: ' + e.getMessage());
            String errorMessage = 'Error storing receipt on case.';
            if(e.getMessage().containsIgnoreCase('FIELD_CUSTOM_VALIDATION_EXCEPTION: This customer is tagged as a high-risk customer so a receipt cannot be created for this customer')) {
                throw new AuraHandledException('This customer is tagged as a high-risk customer so a receipt cannot be created for this customer.');
            } else {
                throw new AuraHandledException('Error storing receipt on case.');
            }
        }
    }

    @AuraEnabled
    public static void storeReceiptOnEOI(Id EOI, Id receiptId) {

        if (EOI == null || receiptId == null) {
            throw new AuraHandledException('EOI ID or Receipt ID is missing.');
        }

        try {
            
            Receipt__c rec = [SELECT Id FROM Receipt__c WHERE Id = :receiptId ];
            rec.EOI__c = EOI; 

            update rec;
            System.debug('Receipt successfully added to Case.');

        } catch (Exception e) {
            System.debug('ERROR updating Case: ' + e.getMessage());
            //throw new AuraHandledException('Error storing receipt on case.');
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Receipt__c> getReceiptsForEOI(String recNumber , String fundTransfer , String btPaymentRef , String recordId) {
        
        String queryString;

        queryString = 'SELECT Id, Name, Bank_Transaction__r.Name,Bank_Trxn__c, Receipt_Date__c,Unidentified__c,Payment_Reference__c,Transaction_Number__c, Receipt_Amount_Number__c, Receipt_Status__c,Receipt_Number__c FROM Receipt__c WHERE ';

        queryString += ' Receipt_Status__c != \'Cancelled\' ';
        queryString += ' AND (Customer_Unit__c = null) '; 
        
        if(recNumber != null && recNumber != '' ){

            recNumber = '%' + recNumber + '%';
            queryString += ' AND ( Name like:recNumber ';
        }
        
        if(fundTransfer != null && fundTransfer != ''){
            fundTransfer = '%' + fundTransfer + '%';
            if(recNumber == null || recNumber == '' )
                queryString += ' AND ( Transaction_Number__c like:fundTransfer ) ';
            else
                queryString += ' OR Transaction_Number__c like:fundTransfer )';
        }else if(recNumber != null && recNumber != ''){
            queryString += ' ) ';
        }
        


        queryString += ' ORDER BY CREATEDDATE DESC limit 200';
        
        System.debug(queryString);

        List<SObject> results = Database.query(queryString);

        return results;
    }
}