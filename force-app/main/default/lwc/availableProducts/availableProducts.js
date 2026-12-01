
import { LightningElement, api } from 'lwc';
import getAvailableProducts from '@salesforce/apex/OrderProductController.getAvailableProducts';
import addProduct from '@salesforce/apex/OrderProductController.addProduct';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const PAGE_SIZE = 50;

export default class AvailableProducts extends LightningElement {
    @api recordId;
    @api isActivated = false;

    products = [];
    searchTerm = '';
    offsetSize = 0;
    isLoading = false;
    hasMore = true;
    error;

    connectedCallback() {
        this.loadProducts();
    }

    async loadProducts(reset = false) {
        if (this.isLoading || (!this.hasMore && !reset)) {
            return;
        }

        this.isLoading = true;

        if (reset) {
            this.offsetSize = 0;
            this.products = [];
            this.hasMore = true;
        }

        try {
            const results = await getAvailableProducts({
                orderId: this.recordId,
                searchTerm: this.searchTerm,
                pageSize: PAGE_SIZE,
                offsetSize: this.offsetSize
            });

            this.products = [...this.products, ...results];
            this.offsetSize += results.length;
            this.hasMore = results.length === PAGE_SIZE;
            this.error = undefined;
        } catch (error) {
            this.error = error;
            this.showToast(
                'Error loading products',
                this.getErrorMessage(error),
                'error'
            );
        } finally {
            this.isLoading = false;
        }
    }

    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.loadProducts(true);
    }

    handleLoadMore() {
        this.loadProducts();
    }

    async handleAddProduct(event) {
        const pricebookEntryId = event.currentTarget.dataset.id;

        try {
            await addProduct({
                orderId: this.recordId,
                pricebookEntryId
            });

            this.showToast(
                'Success',
                'Product added to the Order.',
                'success'
            );

            this.dispatchEvent(new CustomEvent('productadded'));
        } catch (error) {
            this.showToast(
                'Error adding product',
                this.getErrorMessage(error),
                'error'
            );
        }
    }

    get hasProducts() {
        return this.products.length > 0;
    }

    get showLoadMore() {
        return this.hasMore && !this.isLoading && this.hasProducts;
    }

    getErrorMessage(error) {
        return error?.body?.message || error?.message || 'Unknown error';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}