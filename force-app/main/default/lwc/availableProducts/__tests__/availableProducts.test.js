import { createElement } from '@lwc/engine-dom';
import AvailableProducts from 'c/availableProducts';
import getAvailableProducts from '@salesforce/apex/OrderProductController.getAvailableProducts';
import addProduct from '@salesforce/apex/OrderProductController.addProduct';

jest.mock(
    '@salesforce/apex/OrderProductController.getAvailableProducts',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

jest.mock(
    '@salesforce/apex/OrderProductController.addProduct',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

const flushPromises = () => new Promise(resolve => setTimeout(resolve, 0));

const sampleProduct = {
    pricebookEntryId: 'pbe001',
    productName: 'Test Product',
    productCode: 'TEST-001',
    unitPrice: 100
};

describe('c-available-products', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('loads and displays available products', async () => {
        getAvailableProducts.mockResolvedValue([sampleProduct]);

        const element = createElement('c-available-products', {
            is: AvailableProducts
        });

        element.recordId = '801000000000001';
        document.body.appendChild(element);

        await flushPromises();

        expect(getAvailableProducts).toHaveBeenCalled();
        expect(element.shadowRoot.textContent).toContain('Test Product');
        expect(element.shadowRoot.textContent).toContain('TEST-001');
    });

    it('displays an empty message when no products are found', async () => {
        getAvailableProducts.mockResolvedValue([]);

        const element = createElement('c-available-products', {
            is: AvailableProducts
        });

        document.body.appendChild(element);

        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('No products found.');
    });

    it('searches products using the entered search term', async () => {
        getAvailableProducts.mockResolvedValue([sampleProduct]);

        const element = createElement('c-available-products', {
            is: AvailableProducts
        });

        document.body.appendChild(element);
        await flushPromises();

        const searchInput = element.shadowRoot.querySelector('lightning-input');
        searchInput.value = 'Test';

        searchInput.dispatchEvent(new CustomEvent('change'));

        await flushPromises();

        expect(getAvailableProducts).toHaveBeenLastCalledWith({
            orderId: undefined,
            searchTerm: 'Test',
            pageSize: 50,
            offsetSize: 0
        });
    });

    it('loads more products when the Load More button is clicked', async () => {
        const products = Array.from({ length: 50 }, (_, index) => ({
            ...sampleProduct,
            pricebookEntryId: `pbe${index}`,
            productName: `Product ${index}`
        }));

        getAvailableProducts
            .mockResolvedValueOnce(products)
            .mockResolvedValueOnce([{
                ...sampleProduct,
                pricebookEntryId: 'pbe-next',
                productName: 'Next Product'
            }]);

        const element = createElement('c-available-products', {
            is: AvailableProducts
        });

        document.body.appendChild(element);
        await flushPromises();

        const buttons = element.shadowRoot.querySelectorAll('lightning-button');
        const loadMoreButton = buttons[buttons.length - 1];

        expect(loadMoreButton).not.toBeNull();

        loadMoreButton.dispatchEvent(new CustomEvent('click'));

        await flushPromises();

        expect(getAvailableProducts).toHaveBeenCalledTimes(2);
        expect(getAvailableProducts).toHaveBeenLastCalledWith(
            expect.objectContaining({ offsetSize: 50 })
        );
    });

    it('adds a product successfully and dispatches productadded', async () => {
        getAvailableProducts.mockResolvedValue([sampleProduct]);
        addProduct.mockResolvedValue();

        const element = createElement('c-available-products', {
            is: AvailableProducts
        });

        element.recordId = '801000000000001';

        const productAddedHandler = jest.fn();
        element.addEventListener('productadded', productAddedHandler);

        document.body.appendChild(element);
        await flushPromises();

        const addButton = element.shadowRoot.querySelector(
            'lightning-button[data-id="pbe001"]'
        );

        addButton.dispatchEvent(new CustomEvent('click'));

        await flushPromises();

        expect(addProduct).toHaveBeenCalledWith({
            orderId: '801000000000001',
            pricebookEntryId: 'pbe001'
        });

        expect(productAddedHandler).toHaveBeenCalledTimes(1);
    });

    it('handles product loading errors', async () => {
        getAvailableProducts.mockRejectedValue({
            body: { message: 'Loading failed' }
        });

        const element = createElement('c-available-products', {
            is: AvailableProducts
        });

        document.body.appendChild(element);
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('No products found.');
    });

    it('handles product adding errors', async () => {
        getAvailableProducts.mockResolvedValue([sampleProduct]);
        addProduct.mockRejectedValue({
            body: { message: 'Adding failed' }
        });

        const element = createElement('c-available-products', {
            is: AvailableProducts
        });

        document.body.appendChild(element);
        await flushPromises();

        const addButton = element.shadowRoot.querySelector(
            'lightning-button[data-id="pbe001"]'
        );

        addButton.dispatchEvent(new CustomEvent('click'));

        await flushPromises();

        expect(addProduct).toHaveBeenCalled();
    });
});