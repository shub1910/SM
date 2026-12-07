public class CommissionDetailCalcualtion {
    public static void processCommissions(List<Sales_Booking__c> salesBookings) {
        Set<Id> salesBookingIds = new Set<Id>();
        
        Map<Id,Decimal> SbToRegistrationfee=new Map<Id, Decimal>();
        Map<Id,Sales_Booking__c> salesbookingsMap=new Map<Id, Sales_Booking__c>();
        Map<Id, Sales_Booking__c> salesbookingWithPdc=new Map<Id, Sales_Booking__c>();
        Map<Id, Sales_Booking__c> salesbookingWithoutPdc=new Map<Id, Sales_Booking__c>();
        Map<Id, List<Invoice__c>> salesbookingInvoiceMap=new Map<Id, List<Invoice__c>>();
        Map<Id, Boolean> mapSBtoPDC=new map<Id, Boolean>();
        // Collect all Sales Booking IDs
        for (Sales_Booking__c sb : salesBookings) {
            salesBookingIds.add(sb.Id);
            salesbookingsMap.put(sb.Id, sb);
            SbToRegistrationfee.put(sb.Id, sb.Registration_Fees__c );
        }
        
        List<Sales_Booking__c> salesBookinglist=[Select id,Selling_Price__c ,OQOOD__c, (SELECT Id, Sales_Booking__c 
                                     FROM Receipts__r
                                     WHERE  Receipt_Category__c IN ('Installment', 'Token Payment', 'DP')
                                     AND Mode_of_Payment__c = 'Cheque'
                                     AND Cheque_Type__c = 'PDC') from Sales_Booking__c where id in: salesBookingIds ];
        system.debug('salesBookinglist: '+salesBookinglist);
        for(Sales_Booking__c sb:salesBookinglist){
            if(sb.Receipts__r.isEmpty()){
                salesbookingWithoutPdc.put(sb.Id, sb);
            }else{
                salesbookingWithPdc.put(sb.Id, sb);
            }
        }
        system.debug('salesbookingWithPdc: '+salesbookingWithPdc);
        system.debug('salesbookingWithoutPdc: '+salesbookingWithoutPdc);
        // Query all invoices associated with Sales Bookings
        // Map<Id, Decimal> salesBookingToDueAmount = new Map<Id, Decimal>();
        List<Invoice__c> invoices = [SELECT Id, Sales_Booking__c,Invoice_Status__c,Amount_Paid__c, Due_Amount__c,Additional_Charges__c, Additional_Charges__r.Amount__c,
                                     Additional_Charges__r.Charges_Name__c, Payment_Term__r.Installment__c, Payment_Term__r.Percent__c, Payment_Term__c
                                     FROM Invoice__c 
                                     WHERE Sales_Booking__c IN :salesBookingIds AND Invoice_Status__c  IN ('Paid', 'Partially Paid') order by Payment_Term__r.Installment__c asc];
        
        system.debug('invoices: '+invoices);
        if(invoices != null && !invoices.isEmpty()) {
            for (Invoice__c inv :invoices) {
                if(salesbookingInvoiceMap.containsKey(inv.Sales_Booking__c)) {
                    List<Invoice__c> invoiceToAdd=salesbookingInvoiceMap.get(inv.Sales_Booking__c);
                    invoiceToAdd.add(inv);
                    salesbookingInvoiceMap.put(inv.Sales_Booking__c, invoiceToAdd);
                } else if(inv != null) {
                    salesbookingInvoiceMap.put(inv.Sales_Booking__c, new List<Invoice__c>{inv});
                }
            }
        }
        system.debug('salesbookingInvoiceMap: '+salesbookingInvoiceMap);
        Set<Id> eligibleSBforCommission=new Set<Id>();
        //Sales booking without PDC
        if(!salesbookingWithoutPdc.keySet().isEmpty()){
            system.debug('inside Sales booking without PDC: '+salesbookingWithoutPdc);
            for(Id sbId: salesbookingWithoutPdc.KeySet()) {
                Decimal sbSellingPrice = salesbookingWithoutPdc.get(sbId).Selling_Price__c;
                Decimal invvoiceTotalAmount=0;
                Boolean DPTestPassed=false;
                Boolean DLDTestPassed=false;
                Decimal paidPercentToCheck=0;
                if(salesbookingInvoiceMap != null && !salesbookingInvoiceMap.keySet().isEmpty()){
                    List<Invoice__c> invList=salesbookingInvoiceMap.get(sbId);
                    if(invList != null && !invList.isEmpty()) {
                        for(Invoice__c inv: salesbookingInvoiceMap.get(sbId)) {
                            system.debug('withoutPDC inv: '+inv);
                            if(inv.Payment_Term__c != null) {
                                if(inv.Payment_Term__r.Installment__c == 'DP' && inv.Payment_Term__r.Percent__c >= 30 && inv.Invoice_Status__c == 'Paid') {
                                    paidPercentToCheck=30;
                                    if(inv.Amount_Paid__c >= (sbSellingPrice * 0.3)){
                                        DPTestPassed = true;
                                        break;
                                    }
                                }else if(inv.Payment_Term__r.Installment__c == 'DP' && inv.Payment_Term__r.Percent__c >= 10 && inv.Invoice_Status__c == 'Paid'){
                                    paidPercentToCheck=20;
                                    if(inv.Amount_Paid__c >= (sbSellingPrice * 0.1)){
                                        DPTestPassed = true;
                                        break;
                                    }
                                }
                                // if(inv.Invoice_Status__c == 'Paid' && inv.Additional_Charges__c!=null && inv.Additional_Charges__r.Charges_Name__c =='Registration Fees'){
                                //     DLDTestPassed=true;
                                // }
                                invvoiceTotalAmount=invvoiceTotalAmount+inv.Amount_Paid__c;
                            }
                        }
                    }
                }
                if(!DPTestPassed && (invvoiceTotalAmount >=  ((sbSellingPrice/100) * paidPercentToCheck))){
                    DPTestPassed=true;
                }
                if(DPTestPassed){
                    system.debug('salesbookingWithoutPdc:'+salesbookingWithoutPdc.get(sbId));
                    system.debug('salesbookingWithoutPdc OQOOD: '+salesbookingWithoutPdc.get(sbId).OQOOD__c);
                    // if(salesbookingWithoutPdc.get(sbId).OQOOD__c &&  DLDTestPassed ){
                    if(salesbookingWithoutPdc.get(sbId).OQOOD__c){
                        system.debug('without PDC rules met');
                        mapSBtoPDC.put(sbId, false);
                        eligibleSBforCommission.add(sbId);
                    }
                }
            }
        }
        //sales booking with PDC
        if(!salesbookingWithPdc.keySet().isEmpty()){
            system.debug('inside Sales booking with PDC');
            for(Id sbId: salesbookingWithPdc.KeySet()){
                Decimal sbSellingPrice=salesbookingWithPdc.get(sbId).Selling_Price__c;
                Decimal invvoiceTotalAmount=0;
                Boolean DPTestPassed=false;
                Boolean DLDTestPassed=false;
                Decimal paidPercentToCheck=0;
                if(salesbookingInvoiceMap != null && !salesbookingInvoiceMap.keySet().isEmpty()){
                    List<Invoice__c> invList1 = salesbookingInvoiceMap.get(sbId);
                    if(invList1 != null && !invList1.isEmpty()){
                        for(Invoice__c inv: salesbookingInvoiceMap.get(sbId)) {
                            system.debug('withPDC inv: '+inv);
                            if(inv.Payment_Term__c != null) {
                                if(inv.Payment_Term__r.Installment__c == 'DP' && inv.Payment_Term__r.Percent__c >= 30 && inv.Invoice_Status__c == 'Paid') {
                                    paidPercentToCheck=30;
                                    if(inv.Amount_Paid__c >= (sbSellingPrice * 0.3)){
                                        DPTestPassed = true;
                                        break;
                                    }
                                }else if(inv.Payment_Term__r.Installment__c == 'DP' && inv.Payment_Term__r.Percent__c >= 5 && inv.Invoice_Status__c == 'Paid'){
                                    paidPercentToCheck=15;
                                    if(inv.Amount_Paid__c >= (sbSellingPrice * 0.05)){
                                        DPTestPassed = true;
                                        break;
                                    }
                                }
                                // if(inv.Invoice_Status__c == 'Paid' && inv.Additional_Charges__c!=null && inv.Additional_Charges__r.Charges_Name__c =='Registration Fees'){
                                //     DLDTestPassed=true;
                                // }
                                invvoiceTotalAmount=invvoiceTotalAmount+inv.Amount_Paid__c;
                            }


                            // if(inv.Amount_Paid__c >= (sbSellingPrice * 0.15)){
                            //     DPTestPassed=true;
                            //     break;
                            // } else {
                            //     invvoiceTotalAmount=invvoiceTotalAmount+inv.Amount_Paid__c;
                            // }
                            // if(inv.Invoice_Status__c == 'Paid' && inv.Additional_Charges__c!=null && inv.Additional_Charges__r.Charges_Name__c =='Registration Fees'){
                            //     DLDTestPassed=true;
                            // }

                        }
                    }
                }
                if(!DPTestPassed && (invvoiceTotalAmount >=  ((sbSellingPrice/100) * paidPercentToCheck))){
                    DPTestPassed=true;
                }
                if(DPTestPassed){
                    system.debug('salesbookingWithPdc:'+salesbookingWithPdc.get(sbId));
                    system.debug('salesbookingWithPdc OQOOD: '+salesbookingWithPdc.get(sbId).OQOOD__c);
                    // if(salesbookingWithPdc.get(sbId).OQOOD__c &&  DLDTestPassed ){
                    if(salesbookingWithPdc.get(sbId).OQOOD__c){
                        system.debug('with PDC rules met');
                        mapSBtoPDC.put(sbId, true);
                        eligibleSBforCommission.add(sbId);
                    }
                }
            }
        }

        if(!eligibleSBforCommission.isEmpty()){
            System.debug('eligibleSBforCommission: '+eligibleSBforCommission.size());
            System.debug('eligibleSBforCommission recs: '+eligibleSBforCommission);

            // Query to find Sales Bookings that have at least one related Commission Detail record
            Set<Id> salesBookingsWithCommission = new Set<Id>();

            for (AggregateResult ar : [
                SELECT Sales_Booking__c Id FROM Commission_Detail__c 
                WHERE Sales_Booking__c IN :eligibleSBforCommission 
                GROUP BY Sales_Booking__c
            ]) {
                salesBookingsWithCommission.add((Id) ar.get('Id'));
            }

            // Filter out IDs that have commission details
            List<Id> salesBookingsWithoutCommission = new List<Id>();

            for (Id sbId : salesBookingIds) {
                if (!salesBookingsWithCommission.contains(sbId)) {
                    salesBookingsWithoutCommission.add(sbId);
                }
            }

            // create commission detail logic
            List<CreateCommissionDeatil.Requests> requestList=new List<CreateCommissionDeatil.Requests>();
            for(Customer_Unit__c cu: [SELECT Id,Sales_Booking__c  from Customer_Unit__c where Sales_Booking__c In :salesBookingsWithoutCommission]){
                CreateCommissionDeatil.Requests request=new CreateCommissionDeatil.Requests();
                request.salesBookingRec=cu.Sales_Booking__c ;
                request.customerUnitRec=cu.Id;
                request.isWithPDC=mapSBtoPDC.get(cu.Sales_Booking__c);

                requestList.add(request);
            }
            for(CreateCommissionDeatil.Requests request: requestList){
                CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{request});
            }

        }
    }
}