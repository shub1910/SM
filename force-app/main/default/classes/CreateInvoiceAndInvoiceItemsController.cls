public class CreateInvoiceAndInvoiceItemsController {

    @AuraEnabled
    public static Id getUnitName(String salesBookingId) { 
        List<Customer_Unit__c> custUnits = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c =: salesBookingId LIMIT 1];
        
        if(!custUnits.isEmpty()) {
            system.debug('cus id' + custUnits[0].Id);
            return custUnits[0].Id;
        } else {
            return null;
        }
    }
    
    @AuraEnabled
    public static void createInvoiceItems(List<Invoice_Item__c> lstInvoiceItems, Boolean createTransaction, String receiptId, Date glDate, Date applyDate, String paymentTermId) {
        try {
            
            Advance__c adv = new Advance__c();
            Receipt__c rcpt = new Receipt__c();
            if (lstInvoiceItems != null && lstInvoiceItems.size() > 0) {
                Invoice__c inv = [SELECT Id, Customer_Unit__r.Sales_Booking__r.Project__c, Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c, Advance__c, Advance__r.Unallocated_Amount__c, Payment_Term__c, Sync_Invoice_to_Oracle__c, 
                                    Validated__c, Invoice_Category__c, Synched__c, Currency__c  
                                    FROM Invoice__c WHERE Id =: lstInvoiceItems[0].Invoice__c LIMIT 1][0];   
                
                
                
                
                List<Other_Charges__c> otherCharges = [SELECT Id, Name, Price_Number__c, Rate__c, Calculation_Type__c, Charges_Name__c
                                    FROM Other_Charges__c WHERE Project__c =: inv.Customer_Unit__r.Sales_Booking__r.Project__c];
                
                if (createTransaction) {
                    
                    System.debug('The class context ' + inv.Advance__c);

                    if (inv.Advance__c != NULL) {
                        adv = [SELECT Id, Unallocated_Amount__c, Allocated_Amount_Number__c FROM Advance__c
                                WHERE Id =: inv.Advance__c LIMIT 1][0];
                        adv.Allocated_Amount_Number__c = adv.Allocated_Amount_Number__c ?? 0;
                    } else if (String.isNotBlank(receiptId)) {
                        rcpt = [SELECT Id, Unapplied_Amount__c, Applied_Amount_Number__c FROM Receipt__c
                                WHERE Id =: receiptId LIMIT 1][0];
                        rcpt.Applied_Amount_Number__c = rcpt.Applied_Amount_Number__c ?? 0;
                    }

                    Invoice_Item__c invItem = lstInvoiceItems[0]; 
                    invItem.Currency__c = inv.Currency__c;
                    invItem.Paid_Amount__c = invItem.Paid_Amount__c ?? 0;
                    invItem.Due_Amount_Number__c = (inv.Currency__c == 'OMR') ? invItem.Due_Amount_Number__c.setScale(3, RoundingMode.HALF_UP) : invItem.Due_Amount_Number__c.setScale(2, RoundingMode.HALF_UP);
                    invItem.VAT__c = invItem.VAT__c ?? 0;
                    invItem.Discount_Number__c = invItem.Discount_Number__c ?? 0;
                    
                    Decimal vatAmount;
                    Decimal appliedAmount;
                    appliedAmount = lstInvoiceItems[0].Paid_Amount__c;

                    if (inv.Advance__c != NULL) {
                        adv.Allocated_Amount_Number__c = adv.Allocated_Amount_Number__c + appliedAmount;
                        Database.update(adv);
                    } else if (String.isNotBlank(receiptId)) {
                        rcpt.Applied_Amount_Number__c = rcpt.Applied_Amount_Number__c + appliedAmount;
                        Database.update(rcpt);
                    }
                    
                    Database.insert(invItem);
                    
                   
                    
                    if (!String.isEmpty(paymentTermId)) {
                        Payment_Line_Item__c pli = new  Payment_Line_Item__c();
                        pli.Id = paymentTermId;
                        pli.Invoice_Generated__c = true;
                        Database.update(pli);
                    }
                    
                    Transaction__c tr = new Transaction__c();
                    tr.Invoice_Item__c = invItem.Id;
                    if (inv.Advance__c != NULL) {
                        tr.Advance__c = inv.Advance__c;
                    } else if (receiptId != NULL) {
                        tr.Receipt__c = receiptId;
                    }
                    tr.Amount_Number__c = appliedAmount;
                    tr.Trnasaction_Date__c = applyDate;
                    tr.GL_Date__c = glDate;
                    Recursion_Controller.transactionUpdateFromLwc = true;
                    Database.insert(tr);
                } else {
                    lstInvoiceItems[0].Currency__c = inv.Currency__c; 
                    if(lstInvoiceItems[0].Due_Amount_Number__c != null)
                    	lstInvoiceItems[0].Due_Amount_Number__c = (inv.Currency__c == 'OMR') ? lstInvoiceItems[0].Due_Amount_Number__c.setScale(3, RoundingMode.HALF_UP) : lstInvoiceItems[0].Due_Amount_Number__c.setScale(2, RoundingMode.HALF_UP);
                    else
                        lstInvoiceItems[0].Due_Amount_Number__c = 0;                    
                    list<Database.SaveResult> results = Database.insert(lstInvoiceItems, false);
                    Set<Id> invoiceItemIds = new Set<Id>();
                    for(Integer i = 0; i<results.size();i++){
                        if(results[i].isSuccess()){
                            invoiceItemIds.add(results[i].getId());
                        }else{
                            for (Database.Error err : results[i].getErrors()) {
                                System.debug('Error: ' + err.getMessage());
                            }
                        }
                    }
                    // invoiceItemIds.add(lstInvoiceItems.id);
                    System.debug('invoiceItemIds @@@@>>>> '+invoiceItemIds);
                    CreateInvoiceController.populateTransactionType(invoiceItemIds);       
                   
                    if (paymentTermId != null) {
                        Payment_Line_Item__c pli = [SELECT Id, Invoice_Generated__c FROM Payment_Line_Item__c WHERE Id =: paymentTermId LIMIT 1];
                        pli.Invoice_Generated__c = true;
                        Database.update(pli);
                        inv.Payment_Term__c = pli.Id; // Update the invoice with the payment term ID
                    }
                }

                if (inv != null && !inv.Synched__c && inv.Invoice_Category__c != 'Proforma') {
                    if (lstInvoiceItems[0].Item_Type__c != 'Installment') {
                        for (Other_Charges__c other : otherCharges) {
                            if (other.Name == lstInvoiceItems[0].Item_Type__c) {
                                inv.Memo_Line_Name__c = other.Charges_Name__c; 
                                break;
                            }   
                        }
                        
                        inv.Invoice_Description__c = lstInvoiceItems[0].Item_Type__c;
                    }
                    inv.Validated__c = true;
                    inv.Sync_Invoice_to_Oracle__c = true;
                    update inv;
                    
                }
            }
        } catch (Exception e) {
            System.debug(e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static string getCustomerUnitDetails(String salesBookingId){
        system.debug('salesBookingId ::::: '+ salesBookingId);
        return 'success';
    }

    

    @AuraEnabled(cacheable=true)
    public static List<PickListValueSet> getItemTypePicklistValues(){
        List<PickListValueSet> itemTypePicklistValues = new List<PickListValueSet>();
        Schema.DescribeFieldResult fieldDescription = Invoice_Item__c.Item_Type__c.getDescribe();

        for (Schema.PicklistEntry entry : fieldDescription.getPicklistValues()) {
            if(entry.isActive()){
                itemTypePicklistValues.add(new PickListValueSet(entry.getLabel(), entry.getValue()));
            }
        }
        System.debug('itemTypePicklistValues ::::: '+ itemTypePicklistValues);
        return itemTypePicklistValues;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<PickListValueSet> getTransactionTypeValuesForProject(String customerUnitValue){
        List<PickListValueSet> itemTypePicklistValues = new List<PickListValueSet>();
        List<Customer_Unit__c> custUnits = [SELECT Id, Name, Project__c, Project__r.Project_Code__c FROM Customer_Unit__c WHERE Id =: customerUnitValue LIMIT 1];
        String projectId ;
        if(!custUnits.isEmpty()){
            projectId = custUnits[0].Project__c;
        }

        List<Transaction_Type__c> trxTypes = new List<Transaction_Type__c>();
        if(projectId != null && projectId != ''){
            trxTypes = [SELECT Id, Transaction_Type_ID__c, Project__c, Oracle_Transaction_Type_Name__c, Transaction_Category__c FROM Transaction_Type__c WHERE Project__c =: projectId AND Transaction_Category__c = 'Invoice'];
        }
        System.debug('trxTypes ::::: '+ trxTypes);
        if(!trxTypes.isEmpty()){
            for (Transaction_Type__c trxType : trxTypes){
                itemTypePicklistValues.add(new PickListValueSet(trxType.Oracle_Transaction_Type_Name__c, trxType.Oracle_Transaction_Type_Name__c));
            }
        }
        
        System.debug('itemTypePicklistValues ::::: '+ itemTypePicklistValues);
        return itemTypePicklistValues;
    }

    @AuraEnabled(cacheable=true)
    public static Customer_Unit__c getCustUnitVATUsageType(String customerUnitValue){
        Customer_Unit__c custUnit = [SELECT Id, Name, VAT_Usages_Type__c, VAT_Rate__c FROM Customer_Unit__c WHERE Id =: customerUnitValue LIMIT 1];
        return custUnit;
    }

    //Added by Amay for special functionality when triggered from Advance
    @AuraEnabled
    public static ConfigurationWrapper getConfigurationForAdvance(Id advId){
        Advance__c adv =[Select Id, Customer_Unit__c, Customer_Unit__r.Project__c, Customer_Unit__r.Inventory__r.Usage_Type__c,Advance_Amount_Project_Currency__c,
                         Currency__c,Customer_Unit__r.Project__r.Project_Currency__c, Customer_Unit__r.Sales_Booking__c, Unallocated_Amount__c
                         from Advance__c where Id =:advId limit 1][0]; 
        
        Transaction_Type__c trType = [SELECT Id, VAT_Rate__c FROM Transaction_Type__c 
                                     WHERE Project__c = :adv.Customer_Unit__r.Project__c AND Usage_Type__c =: adv.Customer_Unit__r.Inventory__r.Usage_Type__c
                                       AND Billing_Line__c = 'Installment' limit 1
                                     ]?? null;
            
        if(adv.Customer_Unit__c != null){
            List<Payment_Line_Item__c> lstPl = [SELECT Id, Due_Amount_Number__c, Due_Type__c, Name, Installment__c,Payment_Date__c,
                                                Paid_Amount_Number__c, Balance_to_Pay__c, Invoice_Status__c, Final_Amount__c
                                                FROM Payment_Line_Item__c 
                                                WHERE Balance_to_Pay__c > 0.00 AND
                                                Selected_Payment_Plan__r.Is_Active__c = true AND
                                               	Selected_Payment_Plan__r.Customer_Unit__c = : adv.Customer_Unit__c
                                               ];
            
            ConfigurationWrapper ac = new ConfigurationWrapper();
            ac.CustomerUnit = adv.Customer_Unit__c;
            ac.salesBooking = adv.Customer_Unit__r.Sales_Booking__c;
            ac.currencyVal = adv.Customer_Unit__r.Project__r.Project_Currency__c;
            ac.unallocatedAmount = adv.Unallocated_Amount__c;
           // System.debug('test VAT rate '+trType.VAT_Rate__c);
            ac.vatRate = (trType != null && trType.VAT_Rate__c != null) ? trType.VAT_Rate__c : 0;
            ac.amountInProjectCurrency = (adv.Advance_Amount_Project_Currency__c != null) ? adv.Advance_Amount_Project_Currency__c : 0;
            ac.lstPaymentLineItems = lstPl;
            return ac;
        }
        return null;
    }
        
    //Added by Jhilik for invoice creation from Receipt
    @AuraEnabled
    public static ConfigurationWrapper getConfigurationForReceipt(Id receiptId){
        Receipt__c rcpt =[SELECT Id, Unapplied_Amount__c, Applied_Amount_Number__c, Customer_Unit__c, Customer_Unit__r.Project__c, Customer_Unit__r.Inventory__r.Usage_Type__c, Receipt_Amount_Project_Currency__c,
                         Currency__c,Customer_Unit__r.Project__r.Project_Currency__c, Customer_Unit__r.Sales_Booking__c FROM Receipt__c WHERE Id =:receiptId LIMIT 1][0]; 
        
        Transaction_Type__c trType = [SELECT Id, VAT_Rate__c FROM Transaction_Type__c 
                                     WHERE Project__c = :rcpt.Customer_Unit__r.Project__c AND Usage_Type__c =: rcpt.Customer_Unit__r.Inventory__r.Usage_Type__c
                                       AND Billing_Line__c = 'Installment' limit 1
                                     ]?? null;
            
        if(rcpt.Customer_Unit__c != null){
            List<Payment_Line_Item__c> lstPl = [SELECT Id, Due_Amount_Number__c, Due_Type__c, Name, Installment__c,Payment_Date__c,
                                                Paid_Amount_Number__c, Balance_to_Pay__c, Invoice_Status__c, Final_Amount__c
                                                FROM Payment_Line_Item__c 
                                                WHERE Balance_to_Pay__c > 0.00 AND
                                                Selected_Payment_Plan__r.Is_Active__c = true AND
                                               	Selected_Payment_Plan__r.Customer_Unit__c = : rcpt.Customer_Unit__c
                                               ];
            
            ConfigurationWrapper ac = new ConfigurationWrapper();
            ac.CustomerUnit = rcpt.Customer_Unit__c;
            ac.salesBooking = rcpt.Customer_Unit__r.Sales_Booking__c;
            ac.currencyVal = rcpt.Customer_Unit__r.Project__r.Project_Currency__c;
            ac.unallocatedAmount = rcpt.Unapplied_Amount__c;
            ac.vatRate = (trType != null && trType.VAT_Rate__c != null) ? trType.VAT_Rate__c : 0;
            ac.amountInProjectCurrency = (rcpt.Receipt_Amount_Project_Currency__c != null) ? rcpt.Receipt_Amount_Project_Currency__c : 0;
            ac.lstPaymentLineItems = lstPl;
            return ac;
        }
        return null;
    }
    //Added by Rahul for invoice creation from booking
    @AuraEnabled
    public static List<Customer_Unit__c> getSelectedBookingsCustomerUnits(String bookingId){
        try {
            List<Customer_Unit__c> cusUnitList = new List<Customer_Unit__c>();
            cusUnitList = [SELECT Id,Name,Sales_Booking__c from Customer_Unit__c where Sales_Booking__c =: bookingId];
            return cusUnitList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    //Added by Rushda - 22/05/2024 - getting bankMaster based on related project.
	@AuraEnabled
    public static Result getBankMasterCustomerUnits(String cusId){
        Result resultRec = new Result();
        List<Customer_Unit__c> cusUnitList = [Select Id, Name,Project__c,Project__r.Project_Currency__c from Customer_Unit__c where Id=: cusId];
        List<Bank_Master__c> bankList = [Select Id, Name,Account_Type__c,Bank_Branch__r.BranchName__c,Project__c,Project__r.Name,Project__r.Project_Currency__c,Account__c  from Bank_Master__c Where Project__c =: cusUnitList[0].Project__c];
        
        if(bankList != NULL && bankList.size() > 0){
            resultRec.responseMsg = 'success';
            resultRec.bankMasterList = bankList;
            resultRec.projectCurrency = cusUnitList[0].Project__r.Project_Currency__c;
        } else {
            resultRec.responseMsg = 'no bank master found.';
        }
        return resultRec;
    }    
    
    @AuraEnabled
    public static SalesBookingConfiguration getVatMemoLineMap(Id salesBookingId, Id customerUnitId){
        System.debug('SalesBookingId '+salesBookingId+'   Customer unit'+customerUnitId);
        
        
        Sales_Booking__c sb =[Select Id, Project__c, Project__r.Project_Code__c,Selling_Price__c,
                                (Select Id from Customer_Units__r)
                                from Sales_Booking__c where Id =:salesBookingId limit 1][0];
        System.debug('Sales booking Id' + sb.Project__c);
        
        
                    
        Map<String, Decimal> mapMemolineToVat = new Map<String, Decimal>();
        Map<String, Decimal> mapOtherChargesAmount = new Map<String, Decimal>();
        
        if(!String.isBlank(customerUnitId)){
            
            Customer_Unit__c cu = [Select Inventory__r.Usage_Type__c from Customer_Unit__c where Id =:customerUnitId limit 1];
            //invoiceList Added by Balaji
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            invoiceList = [SELECT Id, Name, Invoice_Description__c FROM Invoice__c WHERE Customer_Unit__c =:customerUnitId ];
            
            //This needs to be cleaned up
            for(Transaction_Type__c rec : [Select Id, VAT_Rate__c,VAT_Type_c__c, Memo_Line_Name__c,AR_Transaction_Type_Name__c,Transaction_Type_ID__c,Oracle_Transaction_Type_Name__c from Transaction_Type__c
                                            where Project__c =:sb.Project__c AND AR_Transaction_Type_Name__c Like '%-INV-%'  AND Oracle_Transaction_Type_Name__c !=''
                                            AND Usage_Type__c = : cu.Inventory__r.Usage_Type__c
                                            ]){
                                                	Decimal rateToUse = deriveVatRate(rec);
                                                    List<String> sfTypeNameLst = (rec.Oracle_Transaction_Type_Name__c).split(',');
                                                    for(String sfTtName: sfTypeNameLst){
                                                        if(sfTtName=='DP') {
                                                            continue;
                                                        }
                                                        mapMemolineToVat.put(sfTtName, deriveVatRate(rec));
                                                        system.debug('Value inside Map>>>>' +mapMemolineToVat);


                                                    }
                                                }
            /*
            for(Transaction_Type__c rec : [Select Id, Billing_Line__c, VAT_Rate__c, Memo_Line_Name__c from Transaction_Type__c
                                            where Project__c =:sb.Project__c AND Billing_Line__c ='Installment'
                                            AND Usage_Type__c = : cu.Inventory__r.Usage_Type__c 
                                            ]){
                                                mapMemolineToVat.put(rec.Billing_Line__c, rec.VAT_Rate__c);
                                                System.debug('Filling map 2');
                                            }*/
            for(Other_Charges__c oc : [SELECT Id,Name, Price_Number__c,Rate__c,Calculation_Type__c, Charges_Name__c
                                       FROM Other_Charges__c WHERE Project__c =: sb.Project__c]){
                                           //Added by Balaji -- Start
                                           boolean proceed = true;
                                           for(Invoice__c inv : invoiceList){
                                               if(inv.Invoice_Description__c == oc.Name){
                                                   proceed = false;
                                                   break;
                                               }
                                               
                                           }
                                           //Added by Balaji -- Start
                                           if(proceed){
                                               if(oc.Calculation_Type__c == 'Amount'){
                                               mapOtherChargesAmount.put(oc.Charges_Name__c, oc.Price_Number__c);
                                           }else {
                                               Decimal amount = sb.Selling_Price__c * (oc.Rate__c/100);
                                               mapOtherChargesAmount.put(oc.Charges_Name__c, amount);
                                           }
                                           }
                                       }

        }

        SalesBookingConfiguration configObj = new SalesBookingConfiguration();
        configObj.mapMemolineToVat = mapMemolineToVat;
        configObj.lstCustomerUnits =  sb.Customer_Units__r;
        configObj.mapOtherCharges = mapOtherChargesAmount;
        system.debug('configObj : '+configObj);
        return configObj;
    }
    @AuraEnabled
    public static ConfigurationWrapper getSelectedUnitsInstallmentDetails(String unitId){
        try {
            Customer_Unit__c rcpt =[SELECT Id, Project__c, Inventory__r.Usage_Type__c,
                    Project__r.Project_Currency__c, Sales_Booking__c FROM Customer_Unit__c WHERE Id =:unitId LIMIT 1]; 

            //updated- fetching the customer unit other charges - amar mishra
            Map<String, Customer_Unit_Other_Charges__c> customerUnitOtherCharges = new Map<String, Customer_Unit_Other_Charges__c>();
            List<Customer_Unit_Other_Charges__c> otherCharges = [SELECT Id, Charges_Name__c, Amount__c, Customer_Unit__c, Sales_Booking__c FROM Customer_Unit_Other_Charges__c WHERE Customer_Unit__c =: unitId];
            system.debug('Other charges:' +otherCharges);
            //Populating the map with chargesName as the key
            for (Customer_Unit_Other_Charges__c charge : otherCharges) {
                customerUnitOtherCharges.put(charge.Charges_Name__c, charge);
                System.debug('Adding charge to map: ' + charge.Charges_Name__c + ' -> ' + charge);
            }
            
            
       
        
        Transaction_Type__c trType = [SELECT Id, VAT_Rate__c FROM Transaction_Type__c 
                                     WHERE Project__c = :rcpt.Project__c AND Usage_Type__c =: rcpt.Inventory__r.Usage_Type__c
                                       AND Billing_Line__c = 'Installment' limit 1
                                     ]?? null;
            
        if(rcpt != null){
            List<Payment_Line_Item__c> lstPl = [SELECT Id, Due_Amount_Number__c, Due_Type__c, Name, Installment__c,Payment_Date__c,
                                                Paid_Amount_Number__c, Balance_to_Pay__c, Invoice_Status__c, Final_Amount__c
                                                FROM Payment_Line_Item__c 
                                                WHERE Invoice_Generated__c = false AND //Commented by Balaji
                                                //Balance_to_Pay__c > 0.00 AND //Commented by Balaji
                                                Selected_Payment_Plan__r.Is_Active__c = true AND
                                               	Selected_Payment_Plan__r.Customer_Unit__c = : rcpt.Id
                                               ];
            
            ConfigurationWrapper ac = new ConfigurationWrapper();
            ac.CustomerUnit = rcpt.Id;
            ac.salesBooking = rcpt.Sales_Booking__c;
            ac.currencyVal = rcpt.Project__r.Project_Currency__c;
            ac.unallocatedAmount = 0;
            ac.vatRate = (trType != null && trType.VAT_Rate__c != null) ? trType.VAT_Rate__c : 0;
          //  ac.amountInProjectCurrency = (rcpt.Receipt_Amount_Project_Currency__c != null) ? rcpt.Receipt_Amount_Project_Currency__c : 0;
            ac.lstPaymentLineItems = lstPl;
            ac.customerUnitOtherCharges = customerUnitOtherCharges;
            return ac;
        }
        return null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Boolean ValidateGLDate(String glDate){

        system.debug('glDate >>> '+glDate);
        List<String> lst = glDate.split('-');
        system.debug('lst >>> '+lst);
        String monthName =Utility.getMonthName(Integer.valueOF(lst[1]));
        system.debug('monthName >>> '+monthName+'-'+lst[0].subString(2,4));

        Date myDate = Date.newInstance(Integer.valueOF(lst[0]), Integer.valueOF(lst[1]), Integer.valueOF(lst[0].subString(0,2)));
        
        system.debug('myDate >>> '+myDate);

       List<GL_Period_Master__c> glLst= [select id,Module__c,Status__c,PeriodStartDate__c,PeriodEndDate__c from GL_Period_Master__c where Status__c='Open' AND Module__c='GL' AND PeriodStartDate__c<=:myDate AND PeriodEndDate__c >= :myDate];
       system.debug('glLst >>'+glLst);
       if(glLst!=null && glLst.size()>0){
           return true;
       }
       return false;
   }
    
    //new method for fetching the installments in the add invoice items section - amar mishra
   @AuraEnabled(cacheable=true)
   public static List<PaymentTermOption> getEligiblePaymentLineItemsWithDetails(Id customerUnitId) {
        if(customerUnitId == null){
            return new List<PaymentTermOption>();
        }
        List<Payment_Line_Item__c> paymentLineItemList = [SELECT Id,Name,VAT_Rate__c,Payment_Date__c, VAT_Amount__c, Due_Amount__c,Due_Amount_Number__c ,Due_Days__c, Balance_to_Pay__c, Final_Amount__c, Invoice_Status__c, Selected_Payment_Plan__c,Installment__c, Percent__c, Total_Amount_Incl_VAT__c, Invoice_Generated__c, Selected_Payment_Plan__r.Customer_Unit__c from Payment_Line_Item__c where Invoice_Generated__c = false AND isProformaInvoiceGenerated__c= false AND Selected_Payment_Plan__r.Payment_Plan__r.name !='DLD Payment Plan' AND Selected_Payment_Plan__r.Customer_Unit__c = :customerUnitId ORDER BY CreatedDate DESC];
        List<PaymentTermOption> out = new List<PaymentTermOption>();
        for (Payment_Line_Item__c pli : paymentLineItemList) {
            PaymentTermOption dto = new PaymentTermOption();
            dto.Id = pli.Id;
            dto.Name = pli.Name;
            dto.dueAmount = pli.Due_Amount_Number__c;
            dto.vatRate = pli.VAT_Rate__c;
            dto.invoiceStatus = pli.Invoice_Status__c;
            dto.paymentDate = pli.Payment_Date__c;
            //dto.balanceToPay = pli.Balance_to_Pay__c;
            out.add(dto);
        }
        return out;           
   }

   //Helper method to derive the VAT rate from VAT_Type_c__c field - Amar Mishra
   private static Decimal deriveVatRate(Transaction_Type__c rec) {
        String vt = rec.VAT_Type_c__c != null ? rec.VAT_Type_c__c.trim().toLowerCase() : '';
        if (vt == 'standard vat') return 5;
        if (vt == 'zero rated' || vt == 'out of scope') return 0;
        return rec.VAT_Rate__c != null ? rec.VAT_Rate__c : 0;
   }


   
    public class SalesBookingConfiguration{
        @AuraEnabled
        public Map<String, Decimal> mapMemolineToVat;
        @AuraEnabled
        public List<Customer_Unit__c> lstCustomerUnits;
        @AuraEnabled
        public Map<String, Decimal> mapOtherCharges;
    }
    
    public class ConfigurationWrapper {
        @AuraEnabled
        public Id customerUnit;
        @AuraEnabled
        public Id salesBooking;
        @AuraEnabled
        public String currencyVal;
        @AuraEnabled 
        public Decimal unallocatedAmount;
        @AuraEnabled
        public Decimal vatRate;
        @AuraEnabled
        public List<Payment_Line_Item__c> lstPaymentLineItems;
        @AuraEnabled
        public Decimal amountInProjectCurrency;
        @AuraEnabled public Map<String, Customer_Unit_Other_Charges__c> customerUnitOtherCharges;
    }
    
    public class PickListValueSet {
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String value;
        
        public PickListValueSet(String label, String value){
            this.label = label;
            this.value = value;
        }
    }
    
    public class Result {
        @AuraEnabled
        public String responseMsg{ get;set; }
        @AuraEnabled
        public String projectCurrency{ get;set; }
        @AuraEnabled
        public Customer_Unit__c unitRecord{ get;set; }
        @AuraEnabled
        public List<Bank_Master__c> bankMasterList { get;set; }
    }
    public class PaymentTermOption {
        @AuraEnabled public String Id{ get; set; }
        @AuraEnabled public String Name{ get; set; }
        @AuraEnabled public Decimal dueAmount{ get; set;}
        @AuraEnabled public Decimal vatRate{ get; set;}
        @AuraEnabled public String invoiceStatus {get; set;}
        @AuraEnabled public Date paymentDate {get; set;}
    }
}