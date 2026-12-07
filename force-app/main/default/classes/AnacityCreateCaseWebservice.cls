@RestResource(urlMapping='/samanaSFDC/createcase')
global with sharing class AnacityCreateCaseWebservice {

    // ------- Request Wrapper --------
    global class CaseRequest {
        public String modeOfPayment;      
        public String customerId;
        public String customerunitid;         
        public Datetime transferDateTime; 
        public String currencyy;
        public String CheckNo;
        public String checkType;
        public String paymentType;        
        public String remarks;
        public Decimal amount;
        public String salesBookingId;
        public String email;
        public String eoiId;
     //   public String installmentId;

        public List<FileRequest> attachments;
    }

    // ------- Attachment Wrapper -------
    global class FileRequest {
        public String fileName;
        public String contentType;       // "image/png", "application/pdf"
        public String base64Data;        // Base64 encoded file content
    }

    // ------- Response Wrapper ---------
    global class CaseResponse {
        public Boolean success;
        public String caseId;
        public String casenumber;
        public String message;
    }   

    @HttpPost
    global static CaseResponse createCase() {
        CaseResponse resp = new CaseResponse();
        resp.success = false;

        try {
            // Parse incoming JSON
            String rawBody = RestContext.request.requestBody.toString();
            CaseRequest caseReq = (CaseRequest) JSON.deserialize(rawBody, CaseRequest.class);
            // ---- Get Record Type ID for POP (No SOQL) ----
            Map<String, Schema.RecordTypeInfo> rtMap =
            Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName();
            Id popRecordTypeId = rtMap.get('POP').getRecordTypeId();
            Id accountId;

            /*List<Account> accList = [SELECT Id, PersonEmail
            FROM Account
            WHERE (PersonEmail = :caseReq.email OR Email_Address__c = :caseReq.email)
            AND Id IN (
            SELECT Account__c
            FROM Customer_Unit__c
            WHERE Id = :caseReq.customerunitid
            )
            LIMIT 1
            ];*/
            if(String.isNotBlank(caseReq.customerunitid) && caseReq.customerunitid != ''){
                List<Customer_Unit__c> cuList = [Select Id,Account__c from customer_unit__c 
                                                where Id =: caseReq.customerunitid];
                if (cuList.isEmpty()) {
                    resp.success = false;
                    resp.message = 'No customer unit found';
                    return resp;
                }
                else {
                    accountId= cuList[0].Account__c;
                }
            }
            else if(String.isNotBlank(caseReq.eoiId)){
                List<EOI__c> eoiList = [Select Id,Account__c from EOI__c
                                                 where Id =: caseReq.eoiId];
                if (eoiList.isEmpty()) {
                    resp.success = false;
                    resp.message = 'No eoi found';
                    return resp;
                }
                else {
                    accountId = eoiList[0].Account__c;
                }
            }
            

            

            //Account acc = accList[0];

            // ---- Create Case ----
            Case c = new Case();
            If(caseReq.modeOfPayment == 'Cheque' && caseReq.transferDateTime > Date.today()){
                caseReq.checkType = 'PDC';
            }
            else if(caseReq.modeOfPayment == 'Cheque' && caseReq.transferDateTime <= Date.today()){
                caseReq.checkType = 'CDC';
            }

            c.Mode_of_payment__c     = caseReq.modeOfPayment;
            c.RecordTypeId           = popRecordTypeId;
            c.Existing_Customer_Unit__c = String.isNotBlank(caseReq.customerunitid) ? caseReq.customerunitid : null;
            c.AccountId              = accountId;
            c.Cheque_Type__c         = caseReq.checkType;
            c.Date_of_Transfer__c    = caseReq.transferDateTime;
            c.Date_of_payment__c      = caseReq.transferDateTime.Date();
            if(caseReq.modeOfPayment == 'Cheque'){
                c.Cheque_Number__c    = caseReq.CheckNo;
            }
            c.Currency__c            = caseReq.currencyy;
            c.Source__c              = 'Anacity';
            c.Payment_Type__c        = caseReq.paymentType;
            c.Remarks__c            = caseReq.remarks;
            c.Amount__c              = caseReq.amount;
            c.status                 = 'Pending for Finance Approval';
            c.Sales_Booking__c      = String.isNotBlank(caseReq.salesBookingId) ? caseReq.salesBookingId : null;
            c.EOI__c = String.isNotBlank(caseReq.eoiId) ? caseReq.eoiId: null;

            insert c;

            if(caseReq.modeOfPayment == 'Bank Transfer'){
                POP_Bank_Details__c bankdetails = new POP_Bank_Details__c();
                bankdetails.REF__c = caseReq.CheckNo;
                bankdetails.Date_of_payment__c = Date.today();
                bankdetails.Case__c = c.id;
                bankdetails.Amount__c = caseReq.amount;
                insert bankdetails;
            }
            // ---- Insert Files (ContentVersion) ----
            if (caseReq.attachments != null && !caseReq.attachments.isEmpty()) {
                List<ContentVersion> cvList = new List<ContentVersion>();

                for (FileRequest f : caseReq.attachments) {
                    ContentVersion cv = new ContentVersion();
                    cv.Title = f.fileName;
                    cv.Document_Type__c = 'Proof of Payment';
                    cv.PathOnClient = f.fileName;
                    cv.VersionData = EncodingUtil.base64Decode(f.base64Data);
                    cv.FirstPublishLocationId = c.Id;
                    cvList.add(cv);
                }

                insert cvList;
            }
            Case cas = [Select id,subject,casenumber from Case where id =: c.id Limit 1];
            cas.subject = 'SR - POP : '+ cas.casenumber;
            update cas;
            resp.success = true;
            resp.caseId = c.Id;
            resp.message = 'Case created successfully';
            resp.casenumber =c.casenumber;

        } catch (Exception e) {
            resp.success = false;
            resp.message = 'Error: ' + e.getMessage();
        }

        return resp;
    }
}