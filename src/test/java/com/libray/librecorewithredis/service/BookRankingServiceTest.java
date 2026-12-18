package com.library.librecorewithredis.service;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.ZSetOperations;

import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * Unit tests for the Redis Sorted Set ranking.
 * The Redis template is mocked, so no real Redis is needed.
 */
@ExtendWith(MockitoExtension.class)
class BookRankingServiceTest {

    @Mock
    private StringRedisTemplate stringRedisTemplate;

    @Mock
    private ZSetOperations<String, String> zSetOperations;

    @InjectMocks
    private BookRankingService bookRankingService;

    @Test
    void incrementBookScore_shouldIncrementRankingKeyByOne() {
        when(stringRedisTemplate.opsForZSet()).thenReturn(zSetOperations);

        bookRankingService.incrementBookScore(42);

        // Key is "book:ranking", member is the book id as a string, delta is +1.
        verify(zSetOperations).incrementScore("book:ranking", "42", 1);
    }

    @Test
    void getTopBooks_shouldReturnHighestScoresFirst() {
        Set<ZSetOperations.TypedTuple<String>> expected = Set.of();
        when(stringRedisTemplate.opsForZSet()).thenReturn(zSetOperations);
        when(zSetOperations.reverseRangeWithScores("book:ranking", 0, 9))
                .thenReturn(expected);

        Set<ZSetOperations.TypedTuple<String>> result =
                bookRankingService.getTopBooks(10);

        assertThat(result).isSameAs(expected);
        // limit = 10 means ranks 0..9 in the sorted set.
        verify(zSetOperations).reverseRangeWithScores("book:ranking", 0, 9);
    }

    @Test
    void getTopBooks_withLimitOne_shouldAskForRankZeroOnly() {
        when(stringRedisTemplate.opsForZSet()).thenReturn(zSetOperations);
        when(zSetOperations.reverseRangeWithScores("book:ranking", 0, 0))
                .thenReturn(Set.of());

        bookRankingService.getTopBooks(1);

        verify(zSetOperations).reverseRangeWithScores("book:ranking", 0, 0);
    }
}
