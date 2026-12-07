// Added By Akshay - 01-Jun-2026
// Implements Queueable (in addition to Batchable + Schedulable) so it can be safely launched
// via System.enqueueJob() from within a Batch or @future context (e.g. FT Case closure),
// where Database.executeBatch() is prohibited and throws a silent AsyncException.
// The Queueable execute() method below simply calls Database.executeBatch(this, 50), which IS allowed from a Queueable.
// Fix: Advance Invoices were not being generated after FT closure because executeBatch failed silently.
global class AdvanceInvoicingBatch implements Database.Batchable<sObject>, Schedulable, Queueable {
    List<Id> unitIds = new List<Id>();    
    public void execute(SchedulableContext SC) {
        Database.executeBatch(new AdvanceInvoicingBatch(null), 50);
    }

    // Added By Akshay - 01-Jun-2026
    // Queueable entry point: safely launches this batch via System.enqueueJob() from a Batch or @future context.
    // Calling Database.executeBatch from within a Queueable execute() is permitted by Salesforce.
    public void execute(QueueableContext ctx) {
        Database.executeBatch(this, 50);
    }
    global AdvanceInvoicingBatch() {
    }
    global AdvanceInvoicingBatch(List<Id> unitIds){
        if(unitIds != null)
            this.unitIds = unitIds;
    }

    // Added By Akshay - Overloaded constructor to support dynamic date offsets and Resale Case Context for Advance Invoicing
    Case resaleCaseContext;
    Integer daysOffsetOverride;
    Boolean isFTResaleContext = false;

    global AdvanceInvoicingBatch(List<Id> unitIds, Case resaleCase, Integer daysOffsetOverride){
        if(unitIds != null)
            this.unitIds = unitIds;
        this.resaleCaseContext = resaleCase;
        this.daysOffsetOverride = daysOffsetOverride;
    }

    // Added By Akshay - 4-arg constructor used exclusively by FT Resale closure (isFTResaleContext = true)
    global AdvanceInvoicingBatch(List<Id> unitIds, Case resaleCase, Integer daysOffsetOverride, Boolean isFTResaleContext){
        if(unitIds != null)
            this.unitIds = unitIds;
        this.resaleCaseContext = resaleCase;
        this.daysOffsetOverride = daysOffsetOverride;
        this.isFTResaleContext = isFTResaleContext == true;
    }
    global Database.QueryLocator start(Database.BatchableContext bc) {
        Map<String,AppSetting__mdt> appSettingConstantMap = AppSetting__mdt.getAll();
        Integer receiptDaysBefore = daysOffsetOverride != null ? daysOffsetOverride : Integer.valueOf(appSettingConstantMap.get('Receipt_Date_Adv_Invoice').TextValue__c);
        Decimal customerUnitUnappliedAmt = Decimal.valueOf(appSettingConstantMap.get('CU_Receipt_Unapplied_Amt').TextValue__c);
        Date dtBefore = System.today().addDays(-receiptDaysBefore);

        if(!unitIds.isEmpty()) {
            // Added By Akshay - FT Resale context
            if (isFTResaleContext) {
                Date ftDtBefore = System.today().addDays(1); // include today's receipts
                return Database.getQueryLocator([SELECT Id, Unapplied_Receipt_Amount__c, Unapplied_Amounts__c,
                                                (SELECT id, Unapplied_Amount__c, Fund_available_for_FT_Refund__c FROM Receipts__r WHERE Unapplied_Amount__c > 0 AND Receipt_Date__c < :ftDtBefore AND Oracle_Receipt_Status__c = 'CLEARED' AND Is_Receipt_Reversed__c = false),
                                                (SELECT id, Unapplied_Amount__c, Fund_available_for_FT_Refund__c FROM Credit_Memos__r WHERE Unapplied_Amount__c > 0 AND GL_Date__c < :ftDtBefore AND cancelled__c = false AND RecordType.DeveloperName = 'Applicable'),
                                                (SELECT id FROM Selected_Payment_Plans__r WHERE Is_Active__c = true) FROM Customer_Unit__c WHERE Id IN :unitIds 
                                                AND Unit_Active__c = 'Yes' 
                                                AND Unapplied_Amounts__c > :customerUnitUnappliedAmt 
                                                AND Total_Outstanding_Amount__c < :customerUnitUnappliedAmt
                                                AND (Sales_Booking__r.Token_Acknowledgement__c = true OR Sales_Booking__r.Is_Migrated__c = true)]);
            }
            // Standard path — existing logic unchanged
           return Database.getQueryLocator([SELECT Id,Unapplied_Receipt_Amount__c,Unapplied_Amounts__c,
                                            (SELECT id,Unapplied_Amount__c,Fund_available_for_FT_Refund__c FROM Receipts__r where Unapplied_Amount__c > 0 AND Receipt_Date__c < :dtBefore AND Oracle_Receipt_Status__c='CLEARED' AND Is_Receipt_Reversed__c=false),
                                            (SELECT id,Unapplied_Amount__c,Fund_available_for_FT_Refund__c FROM Credit_Memos__r where Unapplied_Amount__c > 0 AND GL_Date__c < :dtBefore AND cancelled__c = false AND RecordType.DeveloperName = 'Applicable'),
                                            (SELECT id FROM Selected_Payment_Plans__r WHERE Is_Active__c = true) 
                                            FROM Customer_Unit__c WHERE Id IN:unitIds AND
                                            Unit_Active__c = 'Yes' AND 
                                            Unapplied_Amounts__c >: customerUnitUnappliedAmt AND 
                                            Total_Outstanding_Amount__c <: customerUnitUnappliedAmt
                                            AND (Sales_Booking__r.Token_Acknowledgement__c=true OR Sales_Booking__r.Is_Migrated__c=true)]); 
        }
        else {
            //move the static values to custom label/metadata. Jay will be providing where to configure this.
            return Database.getQueryLocator([SELECT Id,Unapplied_Receipt_Amount__c,Unapplied_Amounts__c,
                                            (SELECT id,Unapplied_Amount__c,Fund_available_for_FT_Refund__c FROM Receipts__r where Unapplied_Amount__c > 0 AND Receipt_Date__c < :dtBefore AND Oracle_Receipt_Status__c='CLEARED' AND Is_Receipt_Reversed__c=false),
                                            (SELECT id,Unapplied_Amount__c,Fund_available_for_FT_Refund__c FROM Credit_Memos__r where Unapplied_Amount__c > 0 AND GL_Date__c < :dtBefore AND cancelled__c = false AND RecordType.DeveloperName = 'Applicable'),
                                            (SELECT id FROM Selected_Payment_Plans__r WHERE Is_Active__c = true) 
                                            FROM Customer_Unit__c WHERE Unit_Active__c = 'Yes' AND 
                                            Unapplied_Amounts__c >: customerUnitUnappliedAmt AND 
                                            Total_Outstanding_Amount__c <: customerUnitUnappliedAmt
                                            AND (Sales_Booking__r.Token_Acknowledgement__c=true OR Sales_Booking__r.Is_Migrated__c=true)]);
        }
    }

    global void execute(Database.BatchableContext bc, List<Customer_Unit__c> scope) {
        Map<Id,Decimal> cuUnRecTotalMap = new Map<Id,Decimal>();
        Set<Id> allSppIds = new Set<Id>();
        for(Customer_Unit__c cu : scope){
            Decimal recTotal = 0;
            for(Receipt__c re : cu.Receipts__r){
                recTotal += re.Fund_available_for_FT_Refund__c;
            }
            for(Credit_Memo__c cm : cu.Credit_Memos__r){
                recTotal += cm.Fund_available_for_FT_Refund__c;
            }
            cuUnRecTotalMap.put(cu.Id,recTotal);

            for(Selected_Payment_Plan__c spp : cu.Selected_Payment_Plans__r){
                allSppIds.add(spp.id);
            }
        }

        Map<Id,Decimal> cuPLIAmoMap = new Map<Id,Decimal>();
        Set<String> finalPLIIdSet = new Set<String>();
        for(Payment_Line_Item__c pli : [select id,Payment_Date__c,Due_Amount_Number__c,Total_Amount_Incl_VAT__c,Final_Amount__c,Selected_Payment_Plan__r.Customer_Unit__c,Invoice_Generated__c,isProformaInvoiceGenerated__c from Payment_Line_Item__c 
                                        where Selected_Payment_Plan__c IN :allSppIds AND Final_Amount__c > 0 AND 
                                        Invoice_Generated__c = false
                                        ORDER BY Payment_Date__c ASC])
        {
            Id cuRecId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            Decimal custUnAm = cuUnRecTotalMap.containsKey(cuRecId) ? cuUnRecTotalMap.get(cuRecId) : 0;
            Decimal pliTotalAm = cuPLIAmoMap.containsKey(cuRecId) ? cuPLIAmoMap.get(cuRecId) : 0;
            if(pliTotalAm < custUnAm){
                pliTotalAm += pli.Final_Amount__c;
                cuPLIAmoMap.put(cuRecId,pliTotalAm);
                finalPLIIdSet.add(pli.Id);
            }
        }
        system.debug('finalPLIIdSet>>'+finalPLIIdSet);
        if(!finalPLIIdSet.isEmpty()) {
            // Added By Akshay - Map Advance SubType for invoices generated from Resale FT Closure
            if (isFTResaleContext == true) {
                Map<Id, String> pliToSubTypeMap = new Map<Id, String>();
                for (String pliId : finalPLIIdSet) {
                    pliToSubTypeMap.put((Id)pliId, 'Advance');
                }
                System.enqueueJob(new CreateInvoiceController(new List<String>(finalPLIIdSet), null, pliToSubTypeMap));
            } else {
                System.enqueueJob(new CreateInvoiceController(new List<String>(finalPLIIdSet), null)); 
            }
        }
    }


    global void finish(Database.BatchableContext bc) {        
    }
}