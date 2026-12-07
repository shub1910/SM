/*
* @Author : Jayprakash Bharti
* @CreatedDate : 19th June 2025
* @Description : Bulk integration handler in a batch class
* @TestClass : IntegrationServiceTest
*/

/*****************************************************************************************************
* Version       Author      Date            Comment       
* 1.0           Jayprakash  JUN2025         Implemented Bulk integration handler logic
*****************************************************************************************************/
public without sharing class IntegrationHandlerBatchIterable implements Database.Batchable<SObject>, Database.Stateful , Database.AllowsCallouts{
    
    private string integrationType {get;set;}// Name of integration
    private List<Sobject> recordList {get;set;}
    //private batchIterable iterable;
    private Integer batchSize = 2; // Change if needed
    
    public IntegrationHandlerBatchIterable(String integrationType,  List<Sobject> recordList, Integer batchSize){
        this.integrationType = integrationType;
        this.recordList = recordList;
        this.batchSize = batchSize;
    }
    
    public Iterable<sObject> start(Database.BatchableContext BC) {          

        return new ChunkedIterable(this.recordList, this.batchSize);
    }
    
    public void execute(Database.BatchableContext BC, List<sObject> sObjList) {
        //call the integration handler methods
        OracleCalloutController.run(integrationType,sObjList);
       
    }
    
    public void finish(Database.BatchableContext BC) {}
    
   
    
    //  Custom Iterable Class
    class ChunkedIterable implements Iterable<SObject> {
        private List<SObject> sourceList;
        private Integer chunkSize;

        public ChunkedIterable(List<SObject> sourceList, Integer chunkSize) {
            this.sourceList = sourceList;
            this.chunkSize = chunkSize;
        }

        public Iterator<SObject> iterator() {
            return new ChunkedIterator(sourceList, chunkSize);
        }
    }

    //  Custom Iterator Class
    public class ChunkedIterator implements Iterator<SObject> {
        private List<SObject> flatList = new List<SObject>();
        private Integer index = 0;

        public ChunkedIterator(List<SObject> sourceList, Integer chunkSize) {
            Integer i = 0;
            while (i < sourceList.size()) {
                Integer endp = Math.min(i + chunkSize, sourceList.size());
                for (Integer j = i; j < endp; j++) {
                    flatList.add(sourceList[j]);
                }
                i = endp;
            }
        }

        public Boolean hasNext() {
            return index < flatList.size();
        }

        public SObject next() {
            return flatList[index++];
        }
    }
}