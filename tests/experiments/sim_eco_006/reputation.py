"""87.1, GDD consolidado 62aee3f3. Não arredondar a reputação anual."""
def update(r, q=None, excess=0):
    change = -.10 * (r - 50)
    if q is not None:
        change += .10 * (q - 50) - .5 * excess
    return max(0, min(100, r + max(-5, min(5, change))))


def controls():
    assert __debug__
    for r,q,excess,expected in [(50,70,0,52),(80,40,4,75),(95,60,0,91.5),
                                 (80,None,4,77),(10,100,0,15)]:
        actual=update(r,q,excess)
        assert actual==expected
        print(r,q,excess,actual)


if __name__=='__main__':
    controls()
