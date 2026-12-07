@RestResource(urlMapping='/samanaSFDC/caseretrieve')
global with sharing class AnacityCaseRetrieveWebservice {
    
    @HttpPost
    global static AnacityApiResponse getCaseDetails() {
        
        AnacityApiResponse response = new AnacityApiResponse();
        
        try {
            AnacityRequest reqPayload = (AnacityRequest)
                JSON.deserialize(RestContext.request.requestBody.toString(),AnacityRequest.class);
            if (String.isBlank(reqPayload.customerId)) {
                response = buildErrorResponse(400,'INVALID_REQUEST','customerId is required');
                return response;
            }
            
            system.debug(reqPayload.email );
            system.debug(reqPayload.customerId);
            
            Account acc = [
                SELECT Id, PersonEmail 
                FROM Account 
                WHERE (PersonEmail  = :reqPayload.email  OR Email_Address__c  = :reqPayload.email)
                AND Id IN (
                    SELECT Account__c 
                    FROM Customer_Unit__c 
                    WHERE Id = :reqPayload.customerId
                )
                LIMIT 1
            ];
            
            Id popRTId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('POP').getRecordTypeId();
            List<Case> cases = new List<Case>();
            List<Id> caseIds = new List<Id>(); 
            for(Case c  : [SELECT Id, CaseNumber, Status, Remarks__c, Amount__c, Mode_of_payment__c, ClosedDate, CreatedDate, LastModifiedDate 
                           FROM Case 
                           WHERE AccountId = :acc.Id AND RecordTypeId = :popRTId AND Source__c = 'Anacity' ORDER BY LastModifiedDate ASC]
                
               ){
                   cases.add(c);
                   caseIds.add(c.Id);
               }
            
            
            if (cases.isEmpty()) {
                response = buildErrorResponse(404,'CASE_NOT_FOUND','No POP cases found for the given customerId');
                return response;
            }
            
            Map<Id, List<Task>> caseTaskMap = new Map<Id, List<Task>>();
            for (Task t : [SELECT id,Subject, Status, Description, WhatId, CreatedBy.Name FROM Task WHERE WhatId IN :cases]) {
                if (!caseTaskMap.containsKey(t.WhatId)) {
                    caseTaskMap.put(t.WhatId, new List<Task>());
                }
                caseTaskMap.get(t.WhatId).add(t);
            }
            
            Map<Id,Id> docIds = new Map<Id,Id>();
           // Map<Id,Map<String, String>> Case_Attachments  = new Map<Id, Map<String, String>>();
           Map<Id,String> Case_Attachments  = new Map<Id, String>();
            Map<Id, List<ContentDocumentLink>> caseDocMap = new Map<Id, List<ContentDocumentLink>>();
            for (ContentDocumentLink doc : [SELECT ContentDocument.Title, ContentDocument.Id  , LinkedEntityId , ContentDocument.FileExtension ,ContentDocument.ContentSize ,ContentDocumentId
                                            FROM ContentDocumentLink 
                                            WHERE LinkedEntityId IN :caseIds]) {
                                                if (!caseDocMap.containsKey(doc.LinkedEntityId)) {
                                                    caseDocMap.put(doc.LinkedEntityId, new List<ContentDocumentLink>());
                                                }
                                                caseDocMap.get(doc.LinkedEntityId).add(doc);
                                                docIds.put(doc.ContentDocumentId,doc.LinkedEntityId);                                                
                                            }
            
            
            for(ContentVersion cv : [SELECT Id,ContentDocumentId,VersionData  FROM ContentVersion WHERE ContentDocumentId IN :docIds.KeySet() AND IsLatest = true]) {
                Blob fileBlob = cv.VersionData;
              //  Map<String, String> encrypted = encryptHTML(fileBlob);
                //String base64 = EncodingUtil.base64Encode(fileBlob);
             //   Case_Attachments.put(cv.ContentDocumentId,encrypted);
                Case_Attachments.put(cv.ContentDocumentId,EncodingUtil.base64Encode(fileBlob));
            }
            
            
            
            
            response.success = true;
            response.cases = new List<CaseDTO>();
            for (Case c : cases) {
                CaseDTO caseDto = new CaseDTO();
                caseDto.caseNumber = c.CaseNumber;
                caseDto.status = c.Status;
                caseDto.amount =c.Amount__c;
                caseDto.modeofpayment = c.Mode_of_payment__c;
                caseDto.createddate = c.CreatedDate;
                Set<String> modifiedDateStatuses = new Set<String>{
                 'Rejected',
                'Customer Followed up',
                'Collection Review',
                'Create Receipts for POP'
                };
                if(modifiedDateStatuses.contains(c.Status)) {
                    caseDto.closeddate = c.LastModifiedDate;
                }
                else{
                    caseDto.closeddate = c.ClosedDate;
                } 
                caseDto.remarks = c.Remarks__c;
                if(c.Status == 'Rejected')
                    caseDto.current_status = 'Rejected';
                if(c.Status == 'Closed')
                    caseDto.current_status = 'Approved';
                else
                    caseDto.current_status = 'Pending';
                caseDto.tasks = new List<TaskDTO>();
                if (caseTaskMap.containsKey(c.Id)) {
                    for (Task t : caseTaskMap.get(c.Id)) {
                        caseDto.tasks.add(
                            new TaskDTO(t.Subject, t.Status, t.Description, t.CreatedBy.Name)
                        );
                    }
                }
                caseDto.attachments = new List<docDTO>();
                if (caseDocMap.containsKey(c.Id)) {
                    for (ContentDocumentLink doc : caseDocMap.get(c.Id)) {
                        caseDto.attachments.add(
                            new docDTO(doc.ContentDocument.Title, doc.ContentDocument.FileExtension, String.valueof(doc.ContentDocument.ContentSize) , Case_Attachments.get(doc.ContentDocumentId))
                        );
                    }
                }
                response.cases.add(caseDto);
            }
            
        } catch (QueryException qe) {
            response = buildErrorResponse(404,'ACCOUNT_NOT_FOUND','No account or cases found for the given customerId');
        } catch (Exception e) {
            response = buildErrorResponse(500,'SERVER_ERROR',e.getMessage());
        }
        return response;
    }
    private static AnacityApiResponse buildErrorResponse(
        Integer statusCode,
        String errorCode,
        String message
    ) {
        RestContext.response.statusCode = statusCode;
        AnacityApiResponse res = new AnacityApiResponse();
        res.success = false;
        res.errorCode = errorCode;
        res.message = message;
        return res;
    }
    
    /* public static String getFileAsHtml(Id contentVersionId) {
ContentVersion cv = [SELECT VersionData, FileType, FileExtension, Title 
FROM ContentVersion 
WHERE Id = :contentVersionId 
LIMIT 1];


String extension = cv.FileExtension.toLowerCase();

// 1. If the file is an image
if (new Set<String>{'png', 'jpg', 'jpeg', 'gif'}.contains(extension)) {
return '<img src="data:image/' + extension + ';base64,' + base64 + '" alt="' + cv.Title + '" />';
} 

// 2. If the file is already HTML or Text
if (extension == 'html' || extension == 'txt') {
return fileBlob.toString();
}

// 3. If the file is a PDF
if (extension == 'pdf') {
return '<embed src="data:application/pdf;base64,' + base64 + '" type="application/pdf" width="100%" height="600px" />';
}

// Fallback: Return a link or label
return '<p>File Attached: ' + cv.Title + '.' + extension + ' (Binary Content)</p>';
}*/
    
    
    global class AnacityRequest {
        public String customerId;
        public String email;
    }
    
    global class AnacityApiResponse {
        public Boolean success;
        public String errorCode;
        public String message;
        public List<CaseDTO> cases;
    }
    
    global class CaseDTO {
        public String caseNumber;
        public String status;
        public Datetime createddate;
        public Datetime closeddate;
        public Decimal amount;
        public String modeofpayment;
        public String current_status;
        public String remarks;
        public List<TaskDTO> tasks;
        public List<docDTO> attachments;
    }
    
    global class TaskDTO {
        public String subject;
        public String status;
        public String remarks;
        public String respondedBy;
        
        public TaskDTO(String subject, String status, String remarks, String commentsByUser) {
            this.subject = subject;
            this.status = status;
            this.remarks = remarks;
            this.respondedBy = (commentsByUser.toLowerCase().contains('anacity'))? 'internal' : 'external';
        }
    }
    
    global class docDTO {
        public String Title;
        public String FileType;
        public String Filesize;
      //  public String encryptedData;
        // public String iv;
       public String base64;
        
        public docDTO(String Title, String FileType, String Filesize ,String encryptedDataMap) {
            this.Title = Title;
            this.FileType = FileType;
            this.Filesize = Filesize;
         //   this.encryptedData = encryptedDataMap.get('encryptedData');
           // this.iv = encryptedDataMap.get('iv');
            this.base64 = encryptedDataMap;
        }
    }
    
    
    
    public static Blob getAESKey() {
        Integration_Config__mdt cfg =
            Integration_Config__mdt.getInstance('Default');
        
        if (cfg == null || String.isBlank(cfg.AES_Key__c)) {
            throw new AuraHandledException('AES Key configuration missing');
        }
        return EncodingUtil.base64Decode(cfg.AES_Key__c);
    }
    
    public static Map<String, String> encryptHTML(Blob htmlBlob) {
        
        if (htmlBlob == null) {
            throw new AuraHandledException('HTML content is empty');
        }
        
        Blob aesKey = getAESKey();
        Blob iv = EncodingUtil.base64Decode('blImWN71K8mnPAkaSoQkM7');
        
        if (iv == null || iv.size() != 16) {
            throw new AuraHandledException('Invalid AES IV');
        }
        
        Blob encryptedBlob =
            Crypto.encrypt('AES256', aesKey, iv, htmlBlob);
        
        return new Map<String, String>{
            'encryptedData' => EncodingUtil.base64Encode(encryptedBlob),
                'iv'            => EncodingUtil.base64Encode(iv)
                };
                    }
}