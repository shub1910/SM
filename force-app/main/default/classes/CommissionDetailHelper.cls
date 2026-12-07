public class CommissionDetailHelper {
    
    public static void createCommissionPayables(Map<Id, Commission_Detail__c> newMap, Map<Id, Commission_Detail__c> oldMap) {
        if (oldMap == null) return;
        
        List<CommissionPayable__c> commPayablesToInsert = new List<CommissionPayable__c>();
        List<APInvoiceItemHelper.InvoiceRequest> invoiceRequests = new List<APInvoiceItemHelper.InvoiceRequest>();
        
        for (Commission_Detail__c cd : newMap.values()) {
            
            Boolean statusChanged = (cd.Status__c == 'Pending CFO - Decision' || cd.Status__c == 'Pending CCO - Decision')
                && oldMap.get(cd.Id).Status__c != cd.Status__c;
            if (!statusChanged || cd.Internal_Paid_Manual__c || cd.External_Paid_Manual__c) {
                continue;
            }
            
            Boolean isInternal = cd.Commission_Category__c == 'Internal Commission';
            Boolean isExternal = cd.Commission_Category__c == 'External Commission';
            
            if (isInternal) {
                if (cd.Prop_Consultant__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Prop_Consultant__c, cd.PC_1_Final_Amount__c));
                if (cd.Property_Consultant_2__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Property_Consultant_2__c, cd.PC_2_Final_Amount__c));
                if (cd.Property_Consultant_3__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Property_Consultant_3__c, cd.PC_3_Final_Amount__c));
                
                if (cd.Sales_VP__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Sales_VP__c, cd.Sales_VP_1_Final_Amount__c));
                if (cd.VP_of_Sales_2__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.VP_of_Sales_2__c, cd.Sales_VP_2_Final_Amount__c));
                if (cd.Sales_VP_3__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Sales_VP_3__c, cd.Sales_VP_3_Final_Amount__c));
                
                if (cd.Sales_Director_User__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Sales_Director_User__c, cd.Sales_Director_1_Final_Amount__c));
                if (cd.Sales_Director_2__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Sales_Director_2__c, cd.Sales_Director_2_Final_Amount__c));
                if (cd.Sales_Director_3__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Sales_Director_3__c, cd.Sales_Director_3_Final_Amount__c));
                
                if (cd.Chief_Sales_Officer__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.Chief_Sales_Officer__c, cd.CSO_Final_Amount__c));
                
                if (cd.PV_Agent_User__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.PV_Agent_User__c, cd.PV_Agent_Final_Amount__c));
                if (cd.PVA_Manager_User__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.PVA_Manager_User__c, cd.PVA_Manager_Final_Amount__c));
                if (cd.PV_HOD_User__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.PV_HOD_User__c, cd.PV_HOD_Final_Amount__c));
                if (cd.TS_Agent_User__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.TS_Agent_User__c, cd.TS_Agent_Final_Amount__c));
                if (cd.TSA_Manager_User__c != null)
                    invoiceRequests.add(buildInvoice(cd, cd.TSA_Manager_User__c, cd.TSA_Manager_Final_Amount__c));
            }
            
            if ((isInternal || isExternal) && cd.Agency__c != null) {
                if (isExternal) {
                    CommissionPayable__c agencyPay = new CommissionPayable__c();
                    agencyPay.Commission_Amount__c  = cd.Broker_Commission_Amount_Formula__c;
                    agencyPay.CommissionDetail__c   = cd.Id;
                    agencyPay.Commission_Percent__c = cd.Broker_Commission_Percent__c;
                    agencyPay.Status__c             = 'Invoiced';
                    agencyPay.Agency__c             = cd.Agency__c;
                    agencyPay.VAT_Percentage__c     = cd.VAT_Percentage__c != null ? Integer.valueOf(cd.VAT_Percentage__c) : null;
                    agencyPay.VAT_Amount__c         = cd.VAT_Amount__c;
                    commPayablesToInsert.add(agencyPay);
                }
                AP_Invoice__c agencyInv = buildAPInvoiceForCD(cd.Id, cd.Sales_Booking__c, cd.Customer_Unit__c);
                agencyInv.Due_Amount__c = cd.Broker_Commission_Amount_Formula__c;
                invoiceRequests.add(buildRequest(cd, agencyInv));
            }
        }
        
        List<CommissionPayable__c> payablesFiltered = new List<CommissionPayable__c>();
        for (CommissionPayable__c cp : commPayablesToInsert) {
            if (cp.Commission_Amount__c != null && cp.Commission_Amount__c > 0) {
                payablesFiltered.add(cp);
            }
        }
        
        List<AP_Invoice__c> invoicesFiltered = new List<AP_Invoice__c>();
        List<APInvoiceItemHelper.InvoiceRequest> requestsFiltered = new List<APInvoiceItemHelper.InvoiceRequest>();
        for (APInvoiceItemHelper.InvoiceRequest req : invoiceRequests) {
            if (req.invoice.Due_Amount__c != null && req.invoice.Due_Amount__c > 0) {
                invoicesFiltered.add(req.invoice);
                requestsFiltered.add(req);
            }
        }
        
        if (!payablesFiltered.isEmpty()) {
            try {
                insert payablesFiltered;
            } catch (Exception e) {
                system.debug('Payable Exception ' + e.getMessage());
            }
        }
        
        if (!invoicesFiltered.isEmpty()) {
            Boolean invoicesInserted = false;
            try {
                insert invoicesFiltered;
                invoicesInserted = true;
            } catch (Exception e) {
                system.debug('Invoice Exception ' + e.getMessage());
            }
            
            if (invoicesInserted) {
                try {
                    APInvoiceItemHelper.createItems(requestsFiltered);
                } catch (Exception e) {
                    system.debug('Invoice Item Exception ' + e.getMessage());
                }
            }
        }
    }
    
    private static APInvoiceItemHelper.InvoiceRequest buildInvoice(Commission_Detail__c cd, Id candidateId, Decimal dueAmount) {
        AP_Invoice__c inv = buildAPInvoiceForCD(cd.Id, cd.Sales_Booking__c, cd.Customer_Unit__c);
        inv.Due_Amount__c = dueAmount;
        inv.Candidate__c  = candidateId;
        return buildRequest(cd, inv);
    }
    
    private static APInvoiceItemHelper.InvoiceRequest buildRequest(Commission_Detail__c cd, AP_Invoice__c inv) {
        inv.Commission_Percent__c = cd.Broker_Commission_Percent__c;
        inv.Commission_Amount__c  = cd.Broker_Commission_Amount_Formula__c;
        inv.VAT_Percent__c        = cd.VAT_Percentage__c != null ? Decimal.valueOf(String.valueOf(cd.VAT_Percentage__c)) : null;
        inv.VAT_Amount__c         = cd.VAT_Amount__c;
        return new APInvoiceItemHelper.InvoiceRequest(inv, cd.Commission_Category__c);
    }
    
    public static AP_Invoice__c buildAPInvoiceForCD(Id commissionDetailId, Id salesBookingId, Id customerUnitId) {
        AP_Invoice__c apInv = new AP_Invoice__c();
        apInv.Commission_Detail__c = commissionDetailId;
        apInv.Sales_Booking__c = salesBookingId;
        apInv.Customer_Unit__c = customerUnitId;
        apInv.Invoice_Type__c = 'Commission Payables';
        apInv.Invoice_Category__c = 'Actual';
        apInv.GL_Date__c = Date.today();
        apInv.Billing_Date__c = Date.today();
        apInv.Sync_AP_Invoive_to_Oracle__c = true;
        return apInv;
    }
    
    public static void syncToCREonStatusNew(List<Commission_Detail__c> newList, Map<Id, Commission_Detail__c> oldMap) {
        List<Id> commissionDetailIds = new List<Id>();
        
        for (Commission_Detail__c newRec : newList) {
            Boolean shouldSync = false;
            
            if (oldMap == null) {
                shouldSync = newRec.Sync_To_CRE__c == true;
            } else {
                shouldSync = (newRec.Sync_To_CRE__c == true && oldMap.get(newRec.Id).Sync_To_CRE__c == false);
            }
            
            if (shouldSync && newRec.Rule_Engine_Batch_Id__c == null) {
                commissionDetailIds.add(newRec.Id);
            }
        }
        
        if (!commissionDetailIds.isEmpty()) {
            CommissionDetailOutbound.sendCommissionDetails(commissionDetailIds);
        }
    }
    
    public static void syncCancellationToCRE(List<Commission_Detail__c> newList, Map<Id, Commission_Detail__c> oldMap) {
        List<Id> commissionDetailIds = new List<Id>();
        List<String> cancelledStatusList = new List<String>{'Rejected', 'Invoice Rejected'};
            
            for (Commission_Detail__c newRec : newList) {
                Boolean shouldSync = cancelledStatusList.contains(newRec.Status__c) && !cancelledStatusList.contains(oldMap.get(newRec.Id).Status__c);
                
                if (shouldSync) {
                    commissionDetailIds.add(newRec.Id);
                }
            }
        
        if (!commissionDetailIds.isEmpty()) {
            CommissionDetailOutbound.cancelCommissionDetail(commissionDetailIds);
        }
    }
}