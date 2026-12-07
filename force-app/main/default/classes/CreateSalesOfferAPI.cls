/**
* @File Name : CreateSalesOfferAPI.cls
* @Description :
* @Author :
* @Last Modified By : Amar Mishra
* @Last Modified On : November 20, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | November 6, 2025 |   | Initial Version
**/

@RestResource(urlMapping='/api/createSalesOfferAPI/*')
global with sharing class CreateSalesOfferAPI {
    public static String soId;
    global class Request {
        public String inventoryId;
        public String paymentPlanId;
        public String agencyId; // Added by Manju
        public String agentEmail; // Added by Manju
    }
    
    global class Response {
        public Boolean success;
        public String message;
        //public List<String> inventoryIds;
        public String salesOfferId;
    }
    
    @HttpPost
    global static Response createSalesOffer() {
        RestRequest req = RestContext.request;
        //RestResponse res = RestContext.response;
        Response response = new Response();
        // response.inventoryIds = new List<String>();
        
        try {
            Request input = (Request) JSON.deserialize(req.requestBody.toString(), Request.class);
            if (String.isBlank(input.inventoryId) || String.isBlank(input.paymentPlanId)) {
                throw new AuraHandledException('Inventory ID and Payment Plan ID are required.');
            }
            
            Inventory__c inv = [
                SELECT Id, Unit_Code__c, Project__c, Unit_Type__c, Unit_Price_Number__c 
                FROM Inventory__c 
                WHERE Id = :input.inventoryId 
                LIMIT 1
            ];
            
            Payment_Plan__c plan = [
                SELECT Id, Name, Eligible_Discount__r.Name, Eligible_Discount__c, Eligible_Discount__r.Total_Discount_Percent__c,
				(SELECT Id, Name, Total_Discount_Percent__c FROM Eligible_Discounts__r Order by CreatedDate desc limit 1),
                (SELECT Id, Installment__c, Payment_Milestone__c, Percent__c FROM Payment_Schedules__r) 
                FROM Payment_Plan__c 
                WHERE Id = :input.paymentPlanId 
                LIMIT 1
            ];
            
            Decimal discountPercent = 0;

            if(plan.Eligible_Discounts__r != null && !plan.Eligible_Discounts__r.isEmpty()) {
                discountPercent = plan.Eligible_Discounts__r[0].Total_Discount_Percent__c != null ?
                    			  plan.Eligible_Discounts__r[0].Total_Discount_Percent__c : 0;
                
            }
            
            Decimal sellingPrice = inv.Unit_Price_Number__c - (inv.Unit_Price_Number__c * discountPercent / 100);
            
            // Added by Manju Start
            Id agencyId;
            Id agentId;
            if (!String.isBlank(input.agencyId) && input.agencyId.length() >= 15) {
                try {
                    Id recordId = (Id) input.agencyId;
                    String objectName = recordId.getSObjectType().getDescribe().getName();
                    if(objectName == 'Agency__c') {
                        agencyId = recordId;
                    }
                    
                    if(!String.isBlank(input.agentEmail)) {
                        List<Agency_Employee__c> agents = [SELECT Id FROM Agency_Employee__c WHERE Agent__c =:agencyId AND Signatory_Email__c =:input.agentEmail LIMIT 1];
                        if(!agents.isEmpty()) {
                            agentId = agents[0].Id; 
                        }
                    }
                } catch (Exception e) {
                    system.debug('Exception error-'+ e);
                }
            }
            // Added by Manju End

            Sales_Offer__c so = new Sales_Offer__c(
                Inventory__c = inv.Id,
                Project__c = inv.Project__c,
                Selling_Price__c = sellingPrice,
                Registration_fee__c = 0.04 * sellingPrice,
                Admin_Fees__c = 4200,
                Total_Fees__c = 4200 + (0.04 * sellingPrice),
                Agency__c  = agencyId, // Added by Manju
                Agent__c = agentId // // Added by Manju
            );
            
            if(plan.Eligible_Discounts__r != null && !plan.Eligible_Discounts__r.isEmpty()) {
                so.Eligible_Discount__c = plan.Eligible_Discounts__r[0].Id;
                
            }
            
            Decimal perwithoutDP = 0;
            Decimal amountwithoutDP = 0;
            Integer countwithoutDP = 0;
            
            List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
            
            
            for (Payment_Schedule__c sched : plan.Payment_Schedules__r) {
                Decimal dueAmount = (sellingPrice * sched.Percent__c) / 100; //Initially we were using unit price number, now I have updated it to selling price(discounted) to replicate the exact sales offer creation from salesforce - Amar Mishra
                
                paymentLineItems.add(new Payment_Line_Item__c(
                    Installment__c = sched.Installment__c,
                    Milestone__c = sched.Payment_Milestone__c,
                    Percent__c = sched.Percent__c,
                    Due_Amount_Number__c = dueAmount
                ));
                
                String installment = sched.Installment__c != null ? sched.Installment__c.toLowerCase() : '';
                
                if (!installment.contains('dp')) {
                    perwithoutDP += sched.Percent__c;
                    amountwithoutDP += dueAmount;
                    countwithoutDP++;
                }
            }
            
            
            so.Remaining_Installmet_Per__c = perwithoutDP.setScale(2);
            so.Remaining_Payment_Amount__c = String.valueOf(amountwithoutDP.setScale(2));
            so.Remaining_no_of_Payments__c = String.valueOf(countwithoutDP);
            
            insert so;
            
            Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
                Sales_Offer__c = so.Id,
                Payment_Plan__c = input.paymentPlanId  
            );
            insert spp;
            
            
            for (Payment_Line_Item__c pli : paymentLineItems) {
                pli.Selected_Payment_Plan__c = spp.Id;
            }
            if (!paymentLineItems.isEmpty()) {
                insert paymentLineItems;
            }
            
            GeneratePdfAndSendEmailController.generateAndAttachSO_PDF(
                new Set<Id>{so.Id}, inv.Project__c, inv.Unit_Code__c, inv.Unit_Type__c
            );
            
            response.success = true;
            response.salesOfferId = so.Id;
            response.message = 'Sales Offer created and PDF generated.';
            // response.inventoryIds.add(inv.Id);
            
        } catch (Exception e) {
            response.success = false;
            response.message = 'Error: ' + e.getMessage();
        }
        
        return response;
    }
     @HttpGet
    global static void getSalesOfferPdfBlob() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        
        if(!test.isRunningTest()) {
            soId = req.params.get('salesOfferId');   
        }

        if (String.isBlank(soId)) {
            res.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
                'success' => false,
                    'message' => 'Missing salesOfferId parameter'
                    }));
            res.statusCode = 400;
            return;
        }
        
        try {
            List<ContentDocumentLink> cdlList = [
                SELECT ContentDocumentId 
                FROM ContentDocumentLink 
                WHERE LinkedEntityId = :soId 
                LIMIT 1
            ];
            
            if (cdlList.isEmpty()) {
                res.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
                    'success' => false,
                        'message' => 'No document linked to Sales Offer: ' + soId
                        }));
                res.statusCode = 404;
                return;
            }
            
            List<ContentVersion> versions = [
                SELECT VersionData 
                FROM ContentVersion 
                WHERE ContentDocumentId = :cdlList[0].ContentDocumentId
                ORDER BY CreatedDate DESC 
                LIMIT 1
            ];
            
            if (versions.isEmpty()) {
                res.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
                    'success' => false,
                        'message' => 'No content version found for document.'
                        }));
                res.statusCode = 404;
                return;
            }
            
            // Convert blob to Base64 string
            String base64Pdf = EncodingUtil.base64Encode(versions[0].VersionData);
            
            res.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
                'success' => true,
                    'salesOfferId' => soId,
                    'pdfBase64' => base64Pdf
                    }));
            res.statusCode = 200;
            
        } catch (Exception e) {
            res.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
                'success' => false,
                    'message' => 'Error retrieving PDF: ' + e.getMessage()
                    }));
            res.statusCode = 500;
        }
    }
    
}