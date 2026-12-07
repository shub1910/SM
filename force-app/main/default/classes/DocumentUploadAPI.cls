/*
Blob size should not increase 4mb size 
String shoud be Base64
*/

@RestResource(urlMapping='/documentUploadApi/')
global without sharing class DocumentUploadAPI {

    @HttpPost
    global static void DocumentUploadAPIMethod() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
		String SFID;
        try {
            RequestBodyData reqData = (RequestBodyData) JSON.deserialize(req.requestBody.toString(), RequestBodyData.class);
            
            String EntityType = (String) reqData.EntityType;
            String EntityRefId = (String) reqData.EntityRefId;
            String DocumentName = (String) reqData.DocumentName;
            String fileType = (String) reqData.FileType;
            String fileExtension = (String) reqData.fileExtension;
            
            if(String.isBlank(EntityType) || String.isBlank(EntityRefId) || String.isBlank(DocumentName)|| String.isBlank(fileExtension)){
                string errorMessage='EntityType, EntityRefId, DocumentName, fileExtension are required parameter';
                ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,'','','');
                responseList.add(resp);
            }else{

				if (!(EntityRefId  instanceOf Id)){
					
					String ObjName='';// Project /BankAccount/ BankBranch	//ReceiptMethod/TransactionType
                    String condition='';
                    String queryStr='';
                    
                    if(EntityType=='Account' ){
                        ObjName='Account';
						condition=' Odoo_Id__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }
                    else if(EntityType=='Project' ){
                        ObjName='Project__c';
						condition=' Project_Code__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }
                    else if(EntityType=='Agency' ){
                        ObjName='Agency__c';
						condition=' Odoo_Id__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }
                    else if(EntityType=='Inventory' ){
                        ObjName='Inventory__c';
						condition=' Odoo_Id__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }
                    else if(EntityType=='Sales Booking' ){
                        ObjName='Sales_Booking__c';
						condition=' Odoo_Id__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }
                    else if(EntityType=='Invoice' ){
                        ObjName='Invoice__c';
						condition=' Odoo_Id__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }else if(EntityType=='Receipt' ){
                        ObjName='Receipt__c';
						condition=' Odoo_Id__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }
                    else if(EntityType=='Credit Memo' ){
                        ObjName='Credit_Memo__c';
						condition=' Odoo_Id__c=:EntityRefId';
                        queryStr='select id,name from '+ObjName+' where '+condition;
                    }
                    else{
                        queryStr='';
                        string errorMessage='Expected EntityType is Project/BankAccount/BankBranch/ReceiptMethod/TransactionType';
                        ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,'','','');
                        responseList.add(resp);
                    }

                    if(!String.isBlank(queryStr)){
                        List<sObject> sobjList = Database.query(queryStr);    
                        if(sobjList==null || sobjList.size()<0){
							string errorMessage='Provide EntityType/EntityRefId do not match in Saleforce' ;
							ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,'','','');
							responseList.add(resp);
						}else{
							SFID=sobjList[0].id;
						}
                    }
						
				}else{
					SFID = EntityRefId;
				}
				



				if(!String.isBlank(SFID))
				{
                    /*Document_Samana__c docSam = new Document_Samana__c();
                    docSam.name = DocumentName;
                    docSam.Account__c = SFID;
                    docSam.File_Type__c = fileType;
                    insert docSam;*/

					if(fileExtension=='PDF'||fileExtension=='DOCX'||fileExtension=='DOC'){
						ContentVersion cVersion = new ContentVersion();
						cVersion.PathOnClient = DocumentName+'.'+fileExtension.toLowerCase();
						cVersion.title = DocumentName+'.'+fileExtension.toLowerCase();
						cVersion.versionData = EncodingUtil.base64Decode(reqData.fileData);
                        cversion.Document_Type__c = DocumentName;
						insert cVersion;

						Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:cVersion.Id].ContentDocumentId;

						ContentDocumentLink cdl = New ContentDocumentLink();
						cdl.LinkedEntityId = SFID;
						cdl.ContentDocumentId = conDocId;
						cdl.shareType = 'V';
						Insert cdl;
						
						string resMessage='Document created Successfully.';
						responseList.add(new ResponseWrapper('Success',200,resMessage,EntityRefId,cdl.id,SFID));
					}
					else{
						string errorMessage='fileExtension should be pdf/word';
						responseList.add(new ResponseWrapper('Failure',400,errorMessage,'','',''));
					}
				}		
           
            }
  
        
        }catch(Exception ex) {
            system.debug('ex>>'+ex.getmessage());
            string resMessage=ex.getmessage();
            responseList.add( new ResponseWrapper('Failure',400,resMessage,'','',''));
        } finally {
            system.debug('final responseList >>'+responseList);
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
    }

    // Custom Exception class
    global class MissingParameterException extends Exception {}


    global class RequestBodyData {
		global String EntityType;	// The object API name
        global String EntityRefId; // odoo Id
        global String DocumentName; // Name of the file 
        global String FileType; // 
        global String fileExtension; // file ext- doc/pdf/docx/zip/etc.
		global String fileData; // base64 encoded file
      //  global String SFID;
    }

    global class ResponseWrapper {
        global String status;
        global integer statusCode;
        global String message;
        global String EntityRefId;
		global String createdFileID;
		global String AttachedTo;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String status,Integer statusCode,String message,String EntityRefId,String SfFileID,String attachedTo) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.EntityRefId = EntityRefId;
            this.createdFileID = SfFileID;
            this.AttachedTo=attachedTo;
        }

    }
}