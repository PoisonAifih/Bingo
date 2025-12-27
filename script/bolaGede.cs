using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

public class bolaGede : MonoBehaviour
{
    public GameObject[] bola;
    public GameObject[] bolakecil;

    public Text angkagede;
    public Text huruf;

    public Text angka_k1;
    public Text angka_k2;
    public Text angka_k3;
    public Text angka_k4;

    public Text huruf_k1;
    public Text huruf_k2;
    public Text huruf_k3;
    public Text huruf_k4;

    private int numnow;
    private int num1;
    private int num2;
    private int num3;
    private int num4;

    private kertasbingo kb;

    // Start is called before the first frame update
    void Start()
    {

        kb = FindObjectOfType<kertasbingo>();

        angkagede.text = "";
        huruf.text = "";
        angka_k1.text = "";
        angka_k2.text = "";
        angka_k3.text = "";
        angka_k4.text = "";

        num1 = 0;
        num2 = 0;
        num3 = 0;
        num4 = 0;



        for (int i = 0; i < 4; i++)
        {
            bolakecil[i].SetActive(false);
        }
        for (int i = 0; i < 5; i++)
        {
            bola[i].SetActive(false);
        }
    }

    private void Update()
    {
        if(num1 != 0)
        {
            if (num1 >= 1 && num1 <= 15)
            {
                huruf_k1.text = "B";

            }
            else if (num1 >= 16 && num1 <= 30)
            {
                huruf_k1.text = "I";
            }
            else if (num1 >= 31 && num1 <= 45)
            {
                huruf_k1.text = "N";
            }
            else if (num1 >= 46 && num1 <= 60)
            {
                huruf_k1.text = "G";
            }
            else if (num1 >= 61 && num1 <= 75)
            {
                huruf_k1.text = "O";
            }
        }
        else if (num1 == 0) huruf_k1.text = "";

        if (num2 != 0)
        {
            if (num2 >= 1 && num2 <= 15)
            {
                huruf_k2.text = "B";

            }
            else if (num2 >= 16 && num2 <= 30)
            {
                huruf_k2.text = "I";
            }
            else if (num2 >= 31 && num2 <= 45)
            {
                huruf_k2.text = "N";
            }
            else if (num2 >= 46 && num2 <= 60)
            {
                huruf_k2.text = "G";
            }
            else if (num2 >= 61 && num2 <= 75)
            {
                huruf_k2.text = "O";
            }
        }
        else if (num2 == 0) huruf_k2.text = "";

        if (num3 != 0)
        {
            if (num3 >= 1 && num3 <= 15)
            {
                huruf_k3.text = "B";

            }
            else if (num3 >= 16 && num3 <= 30)
            {
                huruf_k3.text = "I";
            }
            else if (num3 >= 31 && num3 <= 45)
            {
                huruf_k3.text = "N";
            }
            else if (num3 >= 46 && num3 <= 60)
            {
                huruf_k3.text = "G";
            }
            else if (num3 >= 61 && num3 <= 75)
            {
                huruf_k3.text = "O";
            }
        }
        else if (num3 == 0) huruf_k3.text = "";


        if (num4 != 0)
        {
            if (num4 >= 1 && num4 <= 15)
            {
                huruf_k4.text = "B";

            }
            else if (num4 >= 16 && num4 <= 30)
            {
                huruf_k4.text = "I";
            }
            else if (num4 >= 31 && num4 <= 45)
            {
                huruf_k4.text = "N";
            }
            else if (num4 >= 46 && num4 <= 60)
            {
                huruf_k4.text = "G";
            }
            else if (num4 >= 61 && num4 <= 75)
            {
                huruf_k4.text = "O";
            }
        }
        else if (num4 == 0) huruf_k4.text = "";



    }

    public void bignum(int num)
    {
        if (num >= 1 && num <= 15)
        {
            huruf.text = "B";
            bola[0].SetActive(true);
            for (int i = 1; i < 5; i++)
            {
                bola[i].SetActive(false);
            }

        }
        else if (num >= 16 && num <= 30)
        {
            huruf.text = "I";
            bola[1].SetActive(true);
            for (int i = 2; i < 5; i++)
            {
                bola[i].SetActive(false);
            }
        }
        else if (num >= 31 && num <= 45)
        {
            huruf.text = "N";
            bola[2].SetActive(true);
            bola[0].SetActive(false);
            for (int i = 3; i < 5; i++)
            {
                bola[i].SetActive(false);
            }
        }
        else if (num >= 46 && num <= 60)
        {
            huruf.text = "G";
            bola[3].SetActive(true);
            for (int i = 0; i < 3; i++)
            {
                bola[i].SetActive(false);
            }
            for (int i = 4; i < 5; i++)
            {
                bola[i].SetActive(false);
            }
        }
        else if (num >= 61 && num <= 75)
        {
            huruf.text = "O";
            bola[4].SetActive(true);
            for (int i = 0; i < 4; i++)
            {
                bola[i].SetActive(false);
            }
        }

        if (kb.countbutton <= 1)
        {
            numnow = num;
            angkagede.text = num.ToString();
        }
        else if (kb.countbutton == 2)
        {
            bolakecil[0].SetActive(true);
            num1 = numnow;
            numnow = num;
            angkagede.text = num.ToString();
            angka_k1.text = num1.ToString();
        }
        else if (kb.countbutton == 3)
        {
            bolakecil[1].SetActive(true);
            num2 = num1;
            num1 = numnow;
            numnow = num;
            angkagede.text = num.ToString();
            angka_k2.text = num2.ToString();
            angka_k1.text = num1.ToString();
            
        }
        else if (kb.countbutton == 4)
        {
            bolakecil[2].SetActive(true);
            num3 = num2;
            num2 = num1;
            num1 = numnow;
            numnow = num;
            angkagede.text = num.ToString();
            angka_k3.text = num3.ToString();
            angka_k2.text = num2.ToString();
            angka_k1.text = num1.ToString();
          
        }
        else if (kb.countbutton >= 5 && kb.countbutton <= 75)
        {
            bolakecil[3].SetActive(true);
            num4 = num3;
            num3 = num2;
            num2 = num1;
            num1 = numnow;
            numnow = num;
            angkagede.text = num.ToString();
            angka_k4.text = num4.ToString();
            angka_k3.text = num3.ToString();
            angka_k2.text = num2.ToString();
            angka_k1.text = num1.ToString();

        }
    }
}
