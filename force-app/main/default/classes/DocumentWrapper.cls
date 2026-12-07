public without sharing class DocumentWrapper {
    @AuraEnabled
    public String documentType     { get; set; }
    @AuraEnabled
    public String documentNumber   { get; set; }
    @AuraEnabled
    public String documentName     { get; set; }
    @AuraEnabled
    public blob blobFile         { get; set; }
    @AuraEnabled
    public String sObjectName      { get; set; }
    @AuraEnabled
    public String sObjId           { get; set; }
    @AuraEnabled
    public String documentID       { get; set; }
    @AuraEnabled
    public Boolean isUploaded      { get; set; }
    @AuraEnabled
    public String documentIDURL    { get; set; }
    @AuraEnabled
    public String recordId    { get; set; }
    @AuraEnabled
    public boolean hasUrl    { get; set; }
    @AuraEnabled
    public string fileUrl    { get; set; }
    @AuraEnabled
    public string leadId    { get; set; }
    @AuraEnabled
    public string fileType    { get; set; }
    @AuraEnabled
    public Boolean isSalesBookingDocuments    { get; set; }
    @AuraEnabled
    public string UnitName    { get; set; }
    @AuraEnabled
    public string UnitId    { get; set; }
    @AuraEnabled
    public string contentVersionId    { get; set; }
}