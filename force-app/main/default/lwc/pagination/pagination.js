import { LightningElement, api } from 'lwc';

export default class Pagination extends LightningElement {
    @api totalItems = 0;  
    @api pageSize = 10;   
    @api currentPage = 1; 

    get totalPages() {
        return Math.ceil(this.totalItems / this.pageSize);
    }

    get disableFirstPrev() {
        return this.currentPage <= 1;
    }

    get disableNextLast() {
        return this.currentPage >= this.totalPages;
    }

    handleFirstPage() {
        this.currentPage = 1;
        this.dispatchPaginationEvent();
    }

    handlePreviousPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.dispatchPaginationEvent();
        }
    }

    handleNextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.dispatchPaginationEvent();
        }
    }

    handleLastPage() {
        this.currentPage = this.totalPages;
        this.dispatchPaginationEvent();
    }

    dispatchPaginationEvent() {
        const paginationEvent = new CustomEvent('pagechange', {
            detail: {
                currentPage: this.currentPage
            }
        });
        this.dispatchEvent(paginationEvent);
    }
}