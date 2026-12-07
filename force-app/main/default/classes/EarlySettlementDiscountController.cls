/**
* @File Name : EarlySettlementDiscountController.cls
* @Description :
* @Author :Amar Mishra
* @Last Modified By :
* @Last Modified On : July 27, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | July 17, 2025 |   | Initial Version
**/

public  class EarlySettlementDiscountController {
    
    @AuraEnabled
    public static Map<String, Object> getUnitDetails(String customerUnitId) {
        Map<String, Object> response = new Map<String, Object>();
        
        try {
        
            Customer_Unit__c customerUnit = [
                SELECT Id, Name,DP_Paid__c ,Outstanding_Amont__c,Project__r.Name, Account__r.Name, Sales_Booking__c,Selling_Price_Inclusive_VAT__c,
                    Sales_Booking__r.Name, Realise_Collection__c,Sales_Booking__r.Deal_Status__c,
                    Selling_Price_In_AED__c, Paid_Percentage__c,Collection_Agent__r.Name,Collection_Agent__c,
                    Balance_to_Pay__c, Penalty_Amount__c, Collected_Amount__c,Paid_Amount__c

                FROM Customer_Unit__c
                WHERE Id = :customerUnitId
                LIMIT 1
            ];

            // Check if sales booking exists and is not cancelled
            if (customerUnit.Sales_Booking__c == null) {
                response.put('isSuccess', false);
                response.put('isEligible', false);
                response.put('message', 'Unit is not eligible for Early Settlement Discount. No Sales Booking found.');
                return response;
            }
            if (customerUnit.Sales_Booking__r.Deal_Status__c == 'Cancelled' || customerUnit.Sales_Booking__r.Deal_Status__c == 'URF Time Out' || 
                customerUnit.Sales_Booking__r.Deal_Status__c == 'Rejected') {
                response.put('isSuccess', false);
                response.put('isEligible', false);
                //response.put('message', 'Unit is not eligible for Early Settlement Discount. Sales Booking has been cancelled.');
                response.put('message', 'Unit is not eligible for Early Settlement Discount. Sales Booking status is ' + customerUnit.Sales_Booking__r.Deal_Status__c + '.');
                return response;
            }
 
            // Check if down payment is paid
            Boolean isDownPaymentPaid = customerUnit.DP_Paid__c;
            
            // Get financial details
            Decimal totalEligibleAmount = customerUnit.Outstanding_Amont__c != null ? customerUnit.Outstanding_Amont__c : 0;
            Decimal totalOverdue = getTotalOverdueAmount(customerUnitId);
            
            // Prepare unit details for display
            Map<String, Object> unitDetails = new Map<String, Object>();
            unitDetails.put('bookingNumber', customerUnit.Sales_Booking__r.Name);
            unitDetails.put('salesBookingId', customerUnit.Sales_Booking__c);
            unitDetails.put('project', customerUnit.Project__r.Name);
            unitDetails.put('unitName', customerUnit.Name);
            unitDetails.put('accountName', customerUnit.Account__r.Name);
            unitDetails.put('collectAgentName', customerUnit.Collection_Agent__r != null && String.isNotBlank(customerUnit.Collection_Agent__r.Name) ? customerUnit.Collection_Agent__r.Name: '');

            List<Buyer__c> buyers = [SELECT Id, Name, Primary_Party__c FROM Buyer__c WHERE Sales_Booking__c = :customerUnit.Sales_Booking__r.Id AND (Primary_Party__c = false OR Primary_Party__c = null)];
            List<String> nonPrimaryBuyerNames = new List<String>();

            for (Buyer__c b : buyers) {
                nonPrimaryBuyerNames.add(b.Name);
            }
            //Join the non-primary buyer names with commas
            String jointBuyerNames = String.join(nonPrimaryBuyerNames, ', ');
            unitDetails.put('jointBuyerAccount', jointBuyerNames);
            // Financial info
            unitDetails.put('sellingPrice', customerUnit.Selling_Price_In_AED__c);
            unitDetails.put('totalCollection', customerUnit.Realise_Collection__c);
            unitDetails.put('totalCollectionPercentage', customerUnit.Paid_Percentage__c);
            unitDetails.put('totalInstallmentDue', customerUnit.Outstanding_Amont__c);
            unitDetails.put('balanceDueCollection', customerUnit.Outstanding_Amont__c);
            unitDetails.put('totalPenaltyAmount', getTotalPenaltyAmount(customerUnitId));
            
            // Prepare response

            response.put('isDownPaymentPaid', isDownPaymentPaid);
            response.put('unitDetails', unitDetails);
            response.put('totalEligibleAmount', totalEligibleAmount);
            response.put('totalOverdue', totalOverdue);


            List<Debit_Memo__c> debitMemoList = new List<Debit_Memo__c>  ();
            Decimal penaltyBal=0;

            List<Invoice__c> actualInvoices = new List<Invoice__c>  ();
            Decimal balDueCollection=0;
            Decimal  balDueCollectionOther=0;
            Decimal unrealizeCollection = 0;
            Date today = Date.today();
            Date dueLimit = today.addDays(15);
            Decimal totalDueWithin15Days = 0;
            Decimal totalCollection = 0;

            actualInvoices = [SELECT Id, Invoice_Description__c, Invoice_Status__c, BalanceToPay__c ,Invoice_Category__c,Invoice_Due_Date__c FROM Invoice__c WHERE Customer_Unit__c = :customerUnitId AND Cancelled__c = false ORDER BY Invoice_Due_Date__c];



            for (Invoice__c invoice : actualInvoices) {   

                 if ((invoice.Invoice_Category__c == 'Proforma' || invoice.Invoice_Category__c == 'Actual') && 
                    (invoice.Invoice_Status__c == 'Open' ||invoice.Invoice_Status__c == 'Validated' || invoice.Invoice_Status__c == 'Partially Paid') && 
                    invoice.BalanceToPay__c != null && invoice.BalanceToPay__c > 0 && 
                    invoice.Invoice_Due_Date__c != null  && invoice.Invoice_Due_Date__c >= today && invoice.Invoice_Due_Date__c <= dueLimit ) {
                    
                    totalDueWithin15Days += invoice.BalanceToPay__c;
                }
            }

             SOAController soaData = getSOAData(customerUnitId);

             balDueCollection = soaData.balDueCollection;
             balDueCollectionOther = soaData.balDueCollectionOther;
             penaltyBal = soaData.penaltyBal;
             unrealizeCollection = soaData.unrealizeCollection;
             totalCollection = soaData.TotalCollections;


      
            response.put('unrealizeCollection', unrealizeCollection);
            response.put('totalCollection', totalCollection);
            response.put('totalCollectionPercent', totalCollection / customerUnit.Selling_Price_Inclusive_VAT__c);
            response.put('unrealizeCollectionPercent', unrealizeCollection / customerUnit.Selling_Price_Inclusive_VAT__c );
            response.put('balDueCollection', balDueCollection);
            response.put('balDueCollectionOther', balDueCollectionOther);
            response.put('balDueCollOtherWithPenal', balDueCollectionOther+penaltyBal);
            response.put('totalDueWithin15Days',totalDueWithin15Days);

            response.put('isSuccess', true);



        } catch(Exception e) {
            response.put('isSuccess', false);
            response.put('message', 'Error retrieving unit details: ' + e.getMessage());
        }
        
        return response;
    }


     public static SOAController getSOAData(Id recordId) {
        ApexPages.StandardController sc = new ApexPages.StandardController([SELECT Id FROM Customer_Unit__c WHERE Id = :recordId]);
        SOAController soa = new SOAController(sc);
        return soa;
     }
    
    @AuraEnabled
    public static Map<String, Object> getInstallmentDetails(String customerUnitId) {
        Map<String, Object> response = new Map<String, Object>();
        
        try {
            // Query installments for the customer unit
            List<Payment_Line_Item__c> lineItems = [
                SELECT Id, Name
                FROM Payment_Line_Item__c
                WHERE Customer_Unit__c = :customerUnitId
                
            ];
            
            List<Map<String, Object>> installments = new List<Map<String, Object>>();
            
            for(Payment_Line_Item__c item : lineItems) {
                Map<String, Object> installment = new Map<String, Object>();
                installment.put('id', item.Id);
                installment.put('name', item.Name);
                installment.put('paidAmount', item.Paid_Amount__c);
                
                // Only unpaid or partially paid installments can be selected
                Boolean isSelectable;
                installment.put('isSelectable', isSelectable);
                
                installments.add(installment);
            }
            
            response.put('isSuccess', true);
            response.put('installments', installments);
            
        } catch(Exception e) {
            response.put('isSuccess', false);
            response.put('message', 'Error retrieving installment details: ' + e.getMessage());
        }
        
        return response;
    }
    
    @AuraEnabled
    public static Map<String, Object> createEarlySettlementCase(String caseData) {
        Map<String, Object> response = new Map<String, Object>();
        
        try {
            
            Map<String, Object> data = (Map<String, Object>)JSON.deserializeUntyped(caseData);
            
            // Extract values
            String accountId = (String)data.get('accountId');
            String customerUnitId = (String)data.get('customerUnitId');
            String salesBookingId = (String)data.get('salesBookingId');
            String selectedReceiptId = (String)data.get('selectedReceiptId');
            List<Object> selectedReceiptIdsObj = (List<Object>)data.get('selectedReceiptIds');
            List<String> selectedReceiptIds = new List<String>();
            if (selectedReceiptIdsObj != null) {
                for (Object idObj : selectedReceiptIdsObj) {
                    selectedReceiptIds.add((String)idObj);
                }
            }
            List<Object> selectedInstallmentIdsObj = (List<Object>)data.get('selectedInstallmentIds');
            System.debug('selectedInstallmentIdsObj' +selectedInstallmentIdsObj );
            String discountType = (String)data.get('discountType');
            Boolean bcpesValue = (Boolean)data.get('bcpesValue');
            String paymentMonthValue = (String)data.get('paymentMonthValue');
            String remarksValue = (String)data.get('remarksValue');
            Decimal discountPercentage = (Decimal)data.get('discountPercentage');
            Decimal discountAmount = (Decimal)data.get('discountAmount');
            Decimal totalSelectedAmount = (Decimal)data.get('totalSelectedAmount');
            Decimal amountToBePaid = (Decimal)data.get('amountToBePaid');
            Decimal TotalDueWithin15Days = (Decimal)data.get('TotalDueWithin15Days');
            Boolean isCustomerPOA = (Boolean)data.get('isCustomerPOA');
            Decimal totalEligibleAmount = (Decimal)data.get('totalEligibleAmount');
            String comments = (String)data.get('comments');
            
            // Convert selected installment IDs to a list of strings
            List<String> selectedInstallmentIds = new List<String>();
            for(Object idObj : selectedInstallmentIdsObj) {
                selectedInstallmentIds.add((String)idObj);
                System.debug('Selected Installment Ids >>>>>'+selectedInstallmentIds);
            }
            
            // Get record type ID for Early Settlement Discount
            Id recordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Early_Settlement_Discount').getRecordTypeId();
            
            // Create the case
            Case newCase = new Case();
            newCase.AccountId = accountId;
            newCase.RecordTypeId = recordTypeId;
            newCase.Status = 'In-Progress With Collection Manager';
            //newCase.Origin = 'Web';
            newCase.Subject = 'Early Settlement Discount Request';
            newCase.Description = comments;
            newCase.TotalDueWithin15Days__c = TotalDueWithin15Days;
            newCase.Existing_Customer_Unit__c = customerUnitId;
            newCase.Receipt__c = selectedReceiptId;
            newCase.sales_Booking__c = salesBookingId; 
            newCase.RecordTypeId = recordTypeId;
            newCase.Total_Eligible_Discount_Amount__c = totalEligibleAmount;
            newCase.BCP_ES__c = bcpesValue;
            newCase.Payment_month__c = paymentMonthValue;
            newCase.Remarks__c = remarksValue;
            if (data.containsKey('eligibleDiscountPercentage') && data.get('eligibleDiscountPercentage') != null) {
                newCase.Eligible_Discount1__c = (Decimal)data.get('eligibleDiscountPercentage');
            }
            if (data.containsKey('eligibleDiscountAmount') && data.get('eligibleDiscountAmount') != null) {
                newCase.Eligible_Discount__c = (Decimal)data.get('eligibleDiscountAmount');
            }
            if (data.containsKey('settledAmount')) {
                newCase.Settled_Amount__c = (Decimal)data.get('settledAmount');
            }
            if (data.containsKey('calculatedPeriod')) {
                newCase.Calculated_Period__c = (String)data.get('calculatedPeriod');
            }
            insert newCase;

            response.put('isSuccess', true);
            response.put('caseId', newCase.Id);
            response.put('caseNumber', newCase.CaseNumber);
                        
            for(String installmentId : selectedInstallmentIds) {
                
            }
            if (!selectedInstallmentIds.isEmpty()) {
                List<Payment_Line_Item__c> lineItemsToUpdate = [SELECT Id, Case__c FROM Payment_Line_Item__c WHERE Id IN :selectedInstallmentIds];
                for (Payment_Line_Item__c pli : lineItemsToUpdate) {
                    pli.Case__c = newCase.Id;
                }
                update lineItemsToUpdate;
                System.debug('Updated line items with Case Id: ' + newCase.Id);
            }
            // Query the case to get the case number
            Case insertedCase = [SELECT Id, CaseNumber FROM Case WHERE Id = :newCase.Id LIMIT 1];
            
            response.put('isSuccess', true);
            response.put('caseId', newCase.Id);
            response.put('caseNumber', insertedCase.CaseNumber);
            
        } catch(Exception e) {
            response.put('isSuccess', false);
            response.put('message', 'Error creating case: ' + e.getMessage());
        }
        
        return response;
    }
    
    // Helper method to get total overdue amount
    private static Decimal getTotalOverdueAmount(String customerUnitId) {
        Decimal totalOverdue = 0;
        
        List<Payment_Line_Item__c> overdueItems = [
            SELECT  Paid_Amount__c
            FROM Payment_Line_Item__c
            WHERE Customer_Unit__c = :customerUnitId
        ];
         
        return totalOverdue;
    }
    
    // Helper method to get total due within 15 days
    private static Decimal getTotalDueWithin15Days(String customerUnitId) {
        Decimal totalDue = 0;
        Date fifteenDaysFromNow = Date.today().addDays(15);
        
        List<Payment_Line_Item__c> dueItems = [
            SELECT  Paid_Amount__c
            FROM Payment_Line_Item__c
            WHERE Customer_Unit__c = :customerUnitId
            
        ];
        
        return totalDue;
    }
    
    // Helper method to get total penalty amount
    private static Decimal getTotalPenaltyAmount(String customerUnitId) {
        return 0;
    }
    @AuraEnabled(cacheable=true)
    public static List<Receipt__c> getReceiptsByCustomerUnit(Id customerUnitId) {
        return [Select Id,Name,Customer_Unit__c,Oracle_Receipt_Status__c  from Receipt__c where Customer_Unit__c =: customerUnitId AND Oracle_Receipt_Status__c = 'CLEARED' order by CreatedDate DESC];
    }

    @AuraEnabled(cacheable=true)
    Public Static List<String>getNonPrimaryBuyerNames(Id salesBookingId){
        List<Buyer__c> buyers = [Select Id,Name from Buyer__c where Sales_Booking__c =: salesBookingId AND (Primary_Party__c = false OR Primary_Party__c = null)];

        List<String> BuyerNames = new List<String>();
        for(Buyer__c b: buyers ){
            BuyerNames.add(b.Name);
        }
        return BuyerNames;
    }
    @AuraEnabled(cacheable=true)
    public static List<Selected_Payment_Plan__c> getPaymentPlansWithLineItems(Id customerUnitId, Id salesBookingId){
        //List<Sales_Booking__c> salesBookings = [ SELECT Id FROM Sales_Booking__c WHERE Id = :salesBookingId AND Deal_Status__c != 'Cancelled' LIMIT 1];
        List<Sales_Booking__c> salesBookings = [ SELECT Id FROM Sales_Booking__c 
                                       WHERE Id = :salesBookingId 
                                       AND Deal_Status__c NOT IN ('Cancelled', 'URF Time Out', 'Rejected') 
                                       LIMIT 1];
        if (salesBookings.isEmpty()) {
            return new List<Selected_Payment_Plan__c>(); 
        }
        return [
            SELECT Id, Name,  Is_Active__c,Total_Due_Amount__c, Payment_Plan__c,
                (SELECT Id, Name, Balance_to_Pay__c, Final_Amount__c, Payment_Date__c, Due_Amount_Number__c, Paid__c, Total_Amount_Incl_VAT__c,Installment__c
                    FROM Payment_Line_Items__r) FROM Selected_Payment_Plan__c WHERE Customer_Unit__c =: customerUnitId AND Sales_Booking__c =: salesBookingId AND Is_Active__c = true
                    ORDER BY Name];
    }
    @AuraEnabled
    public static void associateCaseNContentVersions(String caseId, List<Id> contentDocumentIds) {
        try {
            System.debug('Associating content documents with case: ' + caseId);
            System.debug('Content document IDs: ' + contentDocumentIds);
            
            if (String.isBlank(caseId) || contentDocumentIds == null || contentDocumentIds.isEmpty()) {
                throw new AuraHandledException('Invalid parameters: Case ID or content document IDs are missing');
            }
            
            List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
            
            for (String docId : contentDocumentIds) {
                // Check if link already exists
                List<ContentDocumentLink> existingLinks = [
                    SELECT Id 
                    FROM ContentDocumentLink 
                    WHERE ContentDocumentId = :docId 
                    AND LinkedEntityId = :caseId 
                    LIMIT 1
                ];
                
                if (existingLinks.isEmpty()) {
                    ContentDocumentLink cdl = new ContentDocumentLink();
                    cdl.ContentDocumentId = docId;
                    cdl.LinkedEntityId = caseId;
                    cdl.ShareType = 'V'; // V = Viewer, C = Collaborator, I = Inferred
                    cdl.Visibility = 'AllUsers';
                    linksToInsert.add(cdl);
                }
            }
            
            if (!linksToInsert.isEmpty()) {
                System.debug('Inserting ' + linksToInsert.size() + ' content document links');
                insert linksToInsert;
                System.debug('Content document links created successfully');
            } else {
                System.debug('No content document links to insert');
            }
        } catch (Exception e) {
            System.debug('Error associating content documents: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to associate content documents: ' + e.getMessage());
        }
    }  

    @AuraEnabled
    public static void uploadFilesForCase(Id caseId, List<Map<String, String>> fileData, String documentType) {
        if (caseId == null || fileData == null || fileData.isEmpty()) {
            throw new AuraHandledException('Case Id and file data are required.');
        }
        if (String.isBlank(documentType)) {
            documentType = 'Additional Document'; // fallback default
        }
        List<String> uploadedDocumentIds = new List<String>();

        for (Map<String, String> file : fileData) {
            String filename = file.get('filename');
            String base64Data = file.get('base64Data');

            if (String.isBlank(filename) || String.isBlank(base64Data)) {
                continue;
            }

            String documentId = UploadFileswithStandardDocuController.uploadFile(
                base64Data,
                filename,
                caseId,
                documentType 
            );
            if (documentId == null) {
                throw new AuraHandledException('Failed to upload file: ' + filename);
            }
            uploadedDocumentIds.add(documentId);
        }
        if (!uploadedDocumentIds.isEmpty()) {
            
            Map<Id, ContentVersion> contentVersionByDocId = new Map<Id, ContentVersion>();
            for (ContentVersion cv : [
                SELECT Id, ContentDocumentId, Title, FileType 
                FROM ContentVersion 
                WHERE ContentDocumentId IN :uploadedDocumentIds AND IsLatest = true
            ]) {
                contentVersionByDocId.put(cv.ContentDocumentId, cv);
            }
            List<Document__c> documentsToInsert = new List<Document__c>();
            for (String docId : uploadedDocumentIds) {
                ContentVersion cv = [SELECT Id, Title, FileType FROM ContentVersion 
                                    WHERE ContentDocumentId = :docId AND IsLatest = true LIMIT 1];
                
                Document__c doc = new Document__c();
                doc.Document_Type__c = 'Early Settlement Document';
                doc.Case__c = caseId; 
                doc.File_Name__c = cv.Title;

                try {
                    String[] parts = cv.Title.split('\\.');
                    if(parts != null && parts.size() > 1) {
                        doc.FileExtension__c = parts[parts.size() - 1];
                    } else {
                        doc.FileExtension__c = cv.FileType;
                    }
                }catch(Exception e) {
                    System.debug('Error extracting file extension: ' + e.getMessage());
                }
                documentsToInsert.add(doc);
            }
            if (!documentsToInsert.isEmpty()) {
                insert documentsToInsert;
            }
            List<ContentDocumentLink> existingLinks = [ SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :caseId AND ContentDocumentId IN :uploadedDocumentIds];
            Set<Id> existingDocIds = new Set<Id>();
            for(ContentDocumentLink cdl : existingLinks) {
                existingDocIds.add(cdl.ContentDocumentId);
            }
           
            
            
        
            List<ContentDocumentLink> links = new List<ContentDocumentLink>();
            for (String docId : uploadedDocumentIds) {
                if (!existingDocIds.contains(Id.valueOf(docId))) {
                      ContentDocumentLink cdl = new ContentDocumentLink();
                      cdl.ContentDocumentId = docId;
                      cdl.LinkedEntityId = caseId;
                      cdl.ShareType = 'V'; // Viewer permission
                      cdl.Visibility = 'AllUsers';
                      links.add(cdl);
                }
              
            }
               if (!links.isEmpty()) {
                    insert links;
                }
        }
    }
    @AuraEnabled
    public static void linkReceiptsToCustomerUnit(Id customerUnitId, List<Id> receiptIds) {
        if (customerUnitId == null || receiptIds == null || receiptIds.isEmpty()) {
            return;
        }
        List<Receipt__c> receiptsToUpdate = [SELECT Id, Customer_Unit__c FROM Receipt__c WHERE Id IN :receiptIds];
        for (Receipt__c r : receiptsToUpdate) {
            r.Customer_Unit__c = customerUnitId;
        }
        update receiptsToUpdate;
    }
    @AuraEnabled
    public Static Void linkReceiptsToCase(Id caseId, List<Id> receiptIds){
        system.debug('linkReceiptsToCase called with caseId: ' + caseId + ' and receiptIds: ' + receiptIds);
        if (caseId == null || receiptIds == null || receiptIds.isEmpty()) {
            return;
        }
        try{
            List<Receipt__c> receiptsToUpdate = [SELECT Id, Case__c FROM Receipt__c WHERE Id IN :receiptIds];
            for (Receipt__c r : receiptsToUpdate) {
                r.Case__c = caseId;
            }
            update receiptsToUpdate;
            System.debug('Receipts updated successfully with Case__c = ' + caseId);
        }catch (Exception e) {
            System.debug('Error updating receipts: ' + e.getMessage());
            throw e;
        }
       
    }
    
    /*@AuraEnabled
    public static void createDocumentRecords(String caseId, String documentData) {
        try {
            System.debug('Creating document records for case: ' + caseId);
            System.debug('Document data: ' + documentData);
            
            if (String.isBlank(caseId) || String.isBlank(documentData)) {
                throw new AuraHandledException('Invalid parameters: Case ID or document data is missing');
            }
            
            List<Map<String, Object>> documents = (List<Map<String, Object>>) JSON.deserializeUntyped(documentData);
            List<Document__c> documentsToInsert = new List<Document__c>();
            
            for (Map<String, Object> doc : documents) {
                String contentDocumentId = (String) doc.get('contentDocumentId');
                String fileName = (String) doc.get('fileName');
                String documentType = (String) doc.get('documentType');
                
                if (String.isBlank(contentDocumentId)) {
                    continue;
                }
                
                // Get the ContentVersion to extract additional details
                List<ContentVersion> versions = [
                    SELECT Id, Title, FileType, FileExtension
                    FROM ContentVersion 
                    WHERE ContentDocumentId = :contentDocumentId 
                    AND IsLatest = true 
                    LIMIT 1
                ];
                
                if (!versions.isEmpty()) {
                    ContentVersion cv = versions[0];
                    
                    Document__c docRecord = new Document__c();
                    docRecord.Document_Type__c = documentType;
                    docRecord.Case__c = caseId;
                    docRecord.File_Name__c = fileName != null ? fileName : cv.Title;
                    docRecord.FileExtension__c = cv.FileExtension;
                    // Add any other required fields
                    
                    documentsToInsert.add(docRecord);
                }
            }
            
            if (!documentsToInsert.isEmpty()) {
                System.debug('Inserting ' + documentsToInsert.size() + ' document records');
                insert documentsToInsert;
                System.debug('Document records created successfully');
            } else {
                System.debug('No document records to insert');
            }
        } catch (Exception e) {
            System.debug('Error creating document records: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to create document records: ' + e.getMessage());
        }
    }*/

    @AuraEnabled
    public static void linkContentDocumentToCase(Id contentDocumentId  , Id caseId) {
        try {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = contentDocumentId;
                cdl.LinkedEntityId = caseId;
                cdl.ShareType = 'V'; // V = Viewer, C = Collaborator, I = Inferred
                cdl.Visibility = 'AllUsers'; // AllUsers, InternalUsers, SharedUsers
                            
                insert cdl;
            // Create a new ContentDocumentLink record
        } catch (Exception e) {
            throw new AuraHandledException('Error linking document to case: ' + e.getMessage());
        }
    }

}