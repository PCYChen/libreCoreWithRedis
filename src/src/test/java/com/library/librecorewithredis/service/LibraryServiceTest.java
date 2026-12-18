package com.library.librecorewithredis.service;

import com.library.librecorewithredis.dao.BookDao;
import com.library.librecorewithredis.dto.BookRequest;
import com.library.librecorewithredis.model.Book;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * Unit tests for LibraryService delegation to the DAO.
 * Note: the @Cacheable/@CachePut/@CacheEvict behaviour needs the Spring
 * cache proxy, so it is not exercised by these plain Mockito tests.
 */
@ExtendWith(MockitoExtension.class)
class LibraryServiceTest {

    @Mock
    private BookDao bookDao;

    @InjectMocks
    private LibraryService libraryService;

    private BookRequest sampleRequest() {
        BookRequest request = new BookRequest();
        request.setTitle("Clean Code");
        request.setAuthor("Robert C. Martin");
        request.setPrice(450);
        return request;
    }

    private Book sampleBook() {
        Book book = new Book();
        book.setBookId(1);
        book.setTitle("Clean Code");
        book.setAuthor("Robert C. Martin");
        book.setPrice(450);
        return book;
    }

    @Test
    void getBookById_shouldReturnBookFromDao() {
        when(bookDao.getBookById(1)).thenReturn(sampleBook());

        Book result = libraryService.getBookById(1);

        assertThat(result).isNotNull();
        assertThat(result.getTitle()).isEqualTo("Clean Code");
    }

    @Test
    void getBookById_shouldReturnNullWhenBookDoesNotExist() {
        when(bookDao.getBookById(999)).thenReturn(null);

        assertThat(libraryService.getBookById(999)).isNull();
    }

    @Test
    void createBook_shouldReturnGeneratedId() {
        BookRequest request = sampleRequest();
        when(bookDao.createBook(request)).thenReturn(1);

        assertThat(libraryService.createBook(request)).isEqualTo(1);
        verify(bookDao).createBook(request);
    }

    @Test
    void updateBook_shouldUpdateThenReturnFreshBook() {
        BookRequest request = sampleRequest();
        when(bookDao.getBookById(1)).thenReturn(sampleBook());

        Book result = libraryService.updateBook(1, request);

        verify(bookDao).updateBook(1, request);
        assertThat(result.getBookId()).isEqualTo(1);
    }

    @Test
    void deleteBookById_shouldDelegateToDao() {
        libraryService.deleteBookById(1);

        verify(bookDao).deleteBookById(1);
    }
}
