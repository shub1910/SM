public class CRM_SyncDocumentToSharepoint {

    public static Sharepoint_Credentials__mdt sharePointCreds;
    public static String getAccessToken(){
        try{
            sharePointCreds   = Sharepoint_Credentials__mdt.getInstance('SP_01');
            String key        = EncodingUtil.urlEncode(sharePointCreds.Client_Id__c,'UTF-8');
            String secret     = EncodingUtil.urlEncode(sharePointCreds.Client_Secret__c,'UTF-8');
            String grant_type = sharePointCreds.Grant_Type__c;
            String resource   = sharePointCreds.Resource__c;
            String endpoint   = sharePointCreds.AuthEndpoint__c;
            
            String messageBody='client_id='+key+
                '&client_secret='+secret+ 
                '&resource='+resource+ 
                '&grant_type='+grant_type;
            
            system.debug('*****messageBody= '+messageBody);
            Http httpToken = new Http();
            HttpRequest req = new HttpRequest();
            req.setBody(messageBody);
            req.setHeader('content-type', 'application/x-www-form-urlencoded');
            req.setHeader('Content-length', String.valueOf(messageBody.length()));
            req.setHeader('Accept', 'application/json');
            req.setMethod('POST'); 
            req.setEndpoint(endpoint);
            
            
            String responseText;
            HttpResponse response = httpToken.send(req);
            
            if(response.getStatusCode()==200){            
                responseText = response.getBody();
                System.debug('Response Text : '+responseText);
                Map<String,object> responseMap =(Map<String,object>)JSON.deserializeUntyped(responseText);  
                string token=String.valueOf(responseMap.get('access_token'));
                System.debug('Token : '+token);
                system.debug('responseMap:' + responseMap);
                return token;
            }
            else{
                responseText = response.getBody();
                system.debug('Response Text : '+responseText);
            }
            return '';
        }
        catch(Exception ex){
            system.debug('********getAccessToken exception = '+ex.getMessage());
            return '';
        }
    }
    
    
    // CRM
    public static Document__c crm_callSharepointFileCreationEndpoint(Id cdId, Document__c doc,  Boolean deleteCd, String updatedFileName){
		
		FileWrapper fileRec= new FileWrapper();

		List<ContentVersion> cvList = [SELECT Id, ContentDocumentId, ContentUrl, ContentBodyId, VersionNumber, Title, Description,
                                 ReasonForChange, SharingOption, PathOnClient, FileType, VersionData,
                                 ContentSize, FileExtension, Origin, ContentLocation, TextPreview, IsMajorVersion, VersionDataUrl
                                 FROM ContentVersion where ContentDocumentId = : cdId Order By CreatedDate Desc limit 1] ;
        
        for(ContentVersion cv : cvList){
                                     
                                     fileRec.VersionData = cv.VersionData;
                                     //fileRec.fileName = cv.Title;
                                     if(updatedFileName != null && updatedFileName != ''){
                                        fileRec.fileName = updatedFileName;
                                        }
                                     fileRec.fileExtension = cv.PathOnClient.split('\\.')[1];
                                     fileRec.fileBody = cv.VersionData;
                                     fileRec.fileType = cv.PathOnClient.split('\\.')[1];
            
        }
        
        
        String token                           = getAccessToken();
        sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
        String folderPath                      = sharePointCreds.Folder_Path__c;
        String fileName                        = '';
        List<Document__c> documentList        = new List<Document__c>();
        String extn                            = '';
        string contentType                     = '';
        String folderPathValue                 = folderPath.replace(' ', '%20');
        Map<String,object> responseMap         = new Map<String,object>();
        String ServerRelativeUrl               = '';
        Map<String,Object> responseRelativeUrl = new Map<String,Object>();
        String completeUrl;
        if(fileRec != null){
            if(fileRec.PathOnClient != null){
                fileName                        = fileRec.PathOnClient.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                extn                            = fileRec.fileExtension;//fileRec.PathOnClient.substringAfter('.');
                contentType                     = ContentType(extn);     
            }
            else{
                fileName                        = fileRec.fileName.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                extn                            = fileRec.fileExtension;
                contentType                     = ContentType(extn);   
            }
            
            system.debug('filename '+fileRec.fileExtension);
            HttpRequest req = new HttpRequest(); 
            system.debug('file base64 > '+fileRec.VersionData);
            system.debug('file base64 > '+fileRec.fileBody);
            req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files/add(url=\''+fileName+'\',overwrite=true)');
            req.setMethod('POST'); 
            req.setHeader('Authorization','Bearer ' + token);
            req.setHeader('Content-type', contentType);
            req.setHeader('accept', 'application/json;odata=verbose');
            Http http = new Http();
            if(fileRec.VersionData != null)
                req.setBodyAsBlob(fileRec.VersionData);
            else
                req.setBodyAsBlob(fileRec.fileBody);
            string DocType ='';
            if(fileRec.DocType != null)
                DocType =fileRec.DocType;
            else
                DocType =fileRec.fileType;
            HTTPResponse response       = http.send(req);
            if(response.getStatusCode() == 200){
                String baseUrl;
                System.debug('Body '+response.getBody());
                responseMap =(Map<String,object>)JSON.deserializeUntyped(response.getBody());
                ServerRelativeUrl      = JSON.serialize(responseMap.get('d'));
                responseRelativeUrl    = (Map<String,Object>)JSON.deserializeUntyped(ServerRelativeUrl);
                baseUrl                = sharePointCreds.Sharepoint_Base_URL__c + '';
                completeUrl            = baseUrl + String.valueOf(responseRelativeUrl.get('ServerRelativeUrl'));
                System.debug('completeUrl ::::: ' + completeUrl);
                // system.debug('docId ::::: '+ docId);
                system.debug('responseRelativeUrl ::::: '+ responseRelativeUrl);
               // doc.Id = docId;
                if(responseRelativeUrl != null ){
                    doc.Unique_Id__c  = string.valueOf(responseRelativeUrl.get('UniqueId'));
                }
                doc.File_URL__c         = completeUrl;
                doc.FileExtension__c    = extn != null ? extn : '';
                
                upsert doc;
                delete [Select Id from ContentDocument where Id =:cdId];
                
                return doc;
                
            }else{
                system.debug('Response : '+ response.getBody());
            }
        }
        
        return null;
    }
    
    /* public static Document__c crm_callSharepointFileCreationEndpointSync(Id cdId, Id docId, Boolean deleteCd){
		
        System.debug('Check doc upload '+cdId + '    >>> '+docId);
		FileWrapper fileRec= new FileWrapper();

		List<ContentVersion> cvList = [SELECT Id, ContentDocumentId, ContentUrl, ContentBodyId, VersionNumber, Title, Description,
                                 ReasonForChange, SharingOption, PathOnClient, FileType, VersionData,
                                 ContentSize, FileExtension, Origin, ContentLocation, TextPreview, IsMajorVersion, VersionDataUrl
                                 FROM ContentVersion where ContentDocumentId = : cdId Order By CreatedDate Desc limit 1] ;
        
        for(ContentVersion cv : cvList){
                                     
                                     fileRec.VersionData = cv.VersionData;
                                     fileRec.fileName = cv.Title;
                                     fileRec.fileExtension = cv.PathOnClient.split('\\.')[1];
                                     fileRec.fileBody = cv.VersionData;
                                     fileRec.fileType = cv.PathOnClient.split('\\.')[1];
            
        }
        
        
        String token                           = getAccessToken();
        sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
        String folderPath                      = sharePointCreds.Folder_Path__c;
        String fileName                        = '';
        List<Document__c> documentList        = new List<Document__c>();
        String extn                            = '';
        string contentType                     = '';
        String folderPathValue                 = folderPath.replace(' ', '%20');
        Map<String,object> responseMap         = new Map<String,object>();
        String ServerRelativeUrl               = '';
        Map<String,Object> responseRelativeUrl = new Map<String,Object>();
        String completeUrl;
        if(fileRec != null){
            if(fileRec.PathOnClient != null){
                fileName                        = fileRec.PathOnClient.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                extn                            = fileRec.fileExtension;//fileRec.PathOnClient.substringAfter('.');
                contentType                     = ContentType(extn);     
            }
            else{
                fileName                        = fileRec.fileName.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                extn                            = fileRec.fileExtension;
                contentType                     = ContentType(extn);   
            }
            
            system.debug('filename '+fileRec.fileExtension);
            HttpRequest req = new HttpRequest(); 
            system.debug('file base64 > '+fileRec.VersionData);
            system.debug('file base64 > '+fileRec.fileBody);
            req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files/add(url=\''+fileName+'\',overwrite=true)');
            req.setMethod('POST'); 
            req.setHeader('Authorization','Bearer ' + token);
            req.setHeader('Content-type', contentType);
            req.setHeader('accept', 'application/json;odata=verbose');
            Http http = new Http();
            if(fileRec.VersionData != null)
                req.setBodyAsBlob(fileRec.VersionData);
            else
                req.setBodyAsBlob(fileRec.fileBody);
            string DocType ='';
            if(fileRec.DocType != null)
                DocType =fileRec.DocType;
            else
                DocType =fileRec.fileType;
            HTTPResponse response       = http.send(req);
            if(response.getStatusCode() == 200){
                String baseUrl;
                System.debug('Body '+response.getBody());
                responseMap =(Map<String,object>)JSON.deserializeUntyped(response.getBody());
                ServerRelativeUrl      = JSON.serialize(responseMap.get('d'));
                responseRelativeUrl    = (Map<String,Object>)JSON.deserializeUntyped(ServerRelativeUrl);
                baseUrl                = sharePointCreds.Sharepoint_Base_URL__c + '';
                completeUrl            = baseUrl + String.valueOf(responseRelativeUrl.get('ServerRelativeUrl'));
                System.debug('completeUrl ::::: ' + completeUrl);
                // system.debug('docId ::::: '+ docId);
                system.debug('responseRelativeUrl ::::: '+ responseRelativeUrl);
                Document__c doc = new Document__c();
                
                if(!String.isBlank(docId)){
                    doc.Id = Id.valueOf(docId);
                }
                
                if(responseRelativeUrl != null ){
                    doc.Unique_Id__c  = string.valueOf(responseRelativeUrl.get('UniqueId'));
                }
                doc.File_URL__c         = completeUrl;
                doc.FileExtension__c    = extn != null ? extn : '';
                
                upsert doc;
                delete [Select Id from ContentDocument where Id =:cdId];
                return doc;
                
            }else{
                system.debug('Response : '+ response.getBody());
            }
        }
        
	return null;        
    }*/
    
    
    /**
* @description retrieve Content Type based on Content Version
*
* @param fileType {string} extension of the file
* @returns {string} content type that will be used in API request as header
*/
    public static string ContentType(string fileType)
    {
        switch on fileType.toLowerCase()
        {
            when 'docx'
            {
                return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
            }
            when 'csv'
            {
                return 'application/vnd.ms-excel';
            }
            when 'wav'
            {
                return 'audio/wav';
            }
            when 'wmv'
            {
                return 'video/x-ms-wmv';
            }
            when 'mp3'
            {
                return 'audio/mpeg';
            }
            when 'mp4'
            {
                return 'video/mp4';
            }
            when 'png'
            {
                return 'image/png';
                
            }
            when 'pdf'
            {
                return 'application/pdf';
                
            }
            when 'txt'
            {
                return 'text/plain';
                
            }
            when else {
                return 'image/jpeg';
            }
        }
    }

    public static String getExtension(String contentType) {
        Map<String, String> contentTypeToExtension = new Map<String, String>{
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => 'docx',
            'application/vnd.ms-excel' => 'csv',
            'audio/wav' => 'wav',
            'video/x-ms-wmv' => 'wmv',
            'audio/mpeg' => 'mp3',
            'video/mp4' => 'mp4',
            'image/png' => 'png',
            'application/pdf' => 'pdf',
            'text/plain' => 'txt',
                'text/csv' => 'csv',
                'image/jpeg' => 'jpeg'
            // Add more mappings as needed
        };
        if(contentType != null && contentTypeToExtension.containsKey(contentType)) {
            return contentTypeToExtension.get(contentType);
        } else {
            // Default extension if content type is unknown
            return 'jpeg';
        }
    }
    
    public class fileWrapper{
        public Blob   VersionData; //input request attribute
        public String PathOnClient; //input request attribute
        public String  DocType;
        public Id     documentId;  //output response attribute
        public String fileName; //input request attribute - fileName should have something like Unit_Name_Customer_Name_FileType_Name
        public String fileExtension; //input request attribute
        public Blob   fileBody; //input request attribute
        public String fileType; //input request attribute
        public Boolean sentFromBrokerPortal; // input for broker portal
    }
    
    public class FileDataResponse{
        @AuraEnabled
        public string Content{ get; set; }
        @AuraEnabled
        public string ContentType{ get; set; }
        @AuraEnabled
        public string FileName{ get; set; }
        @AuraEnabled
        public string ApiStatus{ get; set; }
    }
    

}